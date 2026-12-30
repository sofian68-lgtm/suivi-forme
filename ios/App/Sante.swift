import Foundation
import HealthKit
import CoreLocation // seulement pour lire les trajets déjà dans Santé : l'app ne demande jamais la position

/// Journal des essais automatiques, absent de la version installée.
func trace(_ t: String) {
    #if DEBUG
    let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("trace.txt")
    let l = Data("\(Date()) \(t)\n".utf8)
    if let h = try? FileHandle(forWritingTo: u) { h.seekToEndOfFile(); h.write(l); try? h.close() } else { try? l.write(to: u) }
    #endif
}

/// Lit Apple Santé et écrit les données au format de l'export officiel d'Apple,
/// pour que la page les relise avec le même code que le fichier export.zip.
final class Sante {
    struct Lecture { let xml: Data; let depuis: String }
    enum Erreur: LocalizedError {
        case absente, verrou, reponse
        var errorDescription: String? {
            switch self {
            case .absente: return "Apple Santé n’est pas disponible sur cet appareil."
            case .reponse: return "Santé n’a pas répondu. Touchez « Connecter Apple Santé » pour réessayer."
            case .verrou: return "Santé n’a pas pu être lue. Déverrouillez l’iPhone, puis réessayez."
            }
        }
    }
    let magasin = HKHealthStore()

    private struct Mesure { let id: HKQuantityTypeIdentifier; let unite: HKUnit; let nom: String }
    /// Mesures qui s'additionnent : leur historique complet est lu jour par jour.
    private static let cumulables: Set<HKQuantityTypeIdentifier> = [.stepCount, .activeEnergyBurned, .distanceWalkingRunning, .flightsClimbed, .appleExerciseTime, .appleStandTime]
    private let mesures: [Mesure] = {
        let bpm = HKUnit.count().unitDivided(by: .minute())
        var m = [
            Mesure(id: .distanceWalkingRunning, unite: .meterUnit(with: .kilo), nom: "km"),
            Mesure(id: .flightsClimbed, unite: .count(), nom: "count"),
            Mesure(id: .appleExerciseTime, unite: .minute(), nom: "min"),
            Mesure(id: .appleStandTime, unite: .minute(), nom: "min"),
            Mesure(id: .bodyMass, unite: .gramUnit(with: .kilo), nom: "kg"),
            Mesure(id: .height, unite: .meterUnit(with: .centi), nom: "cm"),
            Mesure(id: .stepCount, unite: .count(), nom: "count"),
            Mesure(id: .activeEnergyBurned, unite: .kilocalorie(), nom: "kcal"),
            Mesure(id: .restingHeartRate, unite: bpm, nom: "count/min"),
            Mesure(id: .heartRate, unite: bpm, nom: "count/min"),
            Mesure(id: .heartRateVariabilitySDNN, unite: .secondUnit(with: .milli), nom: "ms"),
            Mesure(id: .vo2Max, unite: HKUnit(from: "ml/kg*min"), nom: "mL/min·kg"),
            Mesure(id: .walkingAsymmetryPercentage, unite: .percent(), nom: "%"),
            Mesure(id: .walkingDoubleSupportPercentage, unite: .percent(), nom: "%"),
            Mesure(id: .walkingStepLength, unite: .meterUnit(with: .centi), nom: "cm"),
            Mesure(id: .walkingSpeed, unite: HKUnit.meterUnit(with: .kilo).unitDivided(by: .hour()), nom: "km/hr"),
        ]
        if #available(iOS 17.0, *) { m.append(Mesure(id: .timeInDaylight, unite: .minute(), nom: "min")) }
        return m
    }()
    private static let distances: [HKQuantityTypeIdentifier] = [.distanceWalkingRunning, .distanceCycling, .distanceSwimming, .distanceDownhillSnowSports]

    private var aLire: Set<HKObjectType> {
        var s = Set<HKObjectType>(mesures.map { HKQuantityType($0.id) })
        Self.distances.forEach { s.insert(HKQuantityType($0)) }
        s.insert(HKCategoryType(.sleepAnalysis)); s.insert(HKCategoryType(.appleStandHour)); s.insert(HKObjectType.workoutType()); s.insert(HKSeriesType.workoutRoute())
        s.insert(HKCharacteristicType(.dateOfBirth))
        return s
    }

    func lire(jours: Int, fin: @escaping (Result<Lecture, Error>) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else { return fin(.failure(Erreur.absente)) }
        Task {
            let r: Result<Lecture, Error>
            do {
                trace("demande d'autorisation")
                do { try await magasin.requestAuthorization(toShare: aEcrire, read: aLire) } catch {
                    // la fenêtre d'Apple tarde parfois à la première ouverture : on la redemande une fois
                    trace("nouvel essai, \(error)")
                    try await Task.sleep(nanoseconds: 2_000_000_000)
                    try await magasin.requestAuthorization(toShare: aEcrire, read: aLire)
                }
                trace("autorisation répondue")
                #if DEBUG
                try await grainesSiDemande()
                trace("données d'essai prêtes")
                #endif
                r = .success(try await lecture(jours: jours))
                trace("lecture finie")
            } catch let e as HKError where e.code == .errorDatabaseInaccessible { r = .failure(Erreur.verrou) }
            catch { trace("erreur \(error)"); r = .failure(Erreur.reponse) }
            await MainActor.run { fin(r) }
        }
    }

    private var veille: [HKObserverQuery] = []
    /// Prévient quand la montre, la balance ou l'iPhone ajoute une donnée.
    func surveiller(_ f: @escaping () -> Void) {
        guard veille.isEmpty else { return }
        let types: [HKSampleType] = [HKQuantityType(.bodyMass), HKQuantityType(.stepCount), HKQuantityType(.restingHeartRate), HKCategoryType(.sleepAnalysis), .workoutType()]
        veille = types.map { t in
            HKObserverQuery(sampleType: t, predicate: nil) { _, fini, e in
                fini()
                if e == nil { DispatchQueue.main.async(execute: f) }
            }
        }
        veille.forEach(magasin.execute)
    }

    // MARK: écriture du fichier
    private func lecture(jours: Int) async throws -> Lecture {
        let cal = Calendar.current
        let debut = cal.date(byAdding: .day, value: -jours, to: cal.startOfDay(for: Date()))!
        // une nuit commence la veille
        let marge = cal.date(byAdding: .day, value: -1, to: debut)!
        let t = DateFormatter(); t.locale = Locale(identifier: "en_US_POSIX"); t.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        let j = DateFormatter(); j.locale = t.locale; j.dateFormat = "yyyy-MM-dd"
        // première lecture : tout l'historique, y compris les années d'avant
        let tout = jours >= 400
        let periode = HKQuery.predicateForSamples(withStart: marge, end: nil, options: [])
        var x = Data("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<HealthData locale=\"fr_FR\">\n".utf8)
        func ligne(_ s: String) { x.append(contentsOf: s.utf8); x.append(10) }

        if let n = try? magasin.dateOfBirthComponents(), let a = n.year, let m = n.month, let d = n.day {
            ligne(String(format: "<Me HKCharacteristicTypeIdentifierDateOfBirth=\"%04d-%02d-%02d\"/>", a, m, d))
        }
        for m in mesures {
            let lourde = m.id == .heartRate || Self.cumulables.contains(m.id)
            let p = m.id == .height ? nil : tout && !lourde ? HKQuery.predicateForSamples(withStart: .distantPast, end: nil, options: []) : periode
            if tout && Self.cumulables.contains(m.id) {
                for (d, v) in try await parJour(m, avant: marge) {
                    let q = j.string(from: d), z = String(t.string(from: d).suffix(5))
                    ligne("<Record type=\"\(m.id.rawValue)\" sourceName=\"Historique\" unit=\"\(m.nom)\" startDate=\"\(q) 00:00:00 \(z)\" endDate=\"\(q) 23:59:59 \(z)\" value=\"\(v)\"/>")
                }
            }
            let L = try await echantillons(HKQuantityType(m.id), p, limite: m.id == .height ? 1 : HKObjectQueryNoLimit)
            for case let e as HKQuantitySample in L {
                ligne("<Record type=\"\(m.id.rawValue)\" sourceName=\"\(source(e))\" unit=\"\(m.nom)\" startDate=\"\(t.string(from: e.startDate))\" endDate=\"\(t.string(from: e.endDate))\" value=\"\(e.quantity.doubleValue(for: m.unite))\"/>")
            }
        }
        for case let e as HKCategorySample in try await echantillons(HKCategoryType(.sleepAnalysis), tout ? nil : periode, croissant: true) {
            ligne("<Record type=\"HKCategoryTypeIdentifierSleepAnalysis\" sourceName=\"\(source(e))\" startDate=\"\(t.string(from: e.startDate))\" endDate=\"\(t.string(from: e.endDate))\" value=\"\(Self.phase(e.value))\"/>")
        }
        for case let e as HKCategorySample in try await echantillons(HKCategoryType(.appleStandHour), tout ? nil : periode, croissant: true) where e.value == HKCategoryValueAppleStandHour.stood.rawValue {
            ligne("<Record type=\"HKCategoryTypeIdentifierAppleStandHour\" sourceName=\"\(source(e))\" startDate=\"\(t.string(from: e.startDate))\" endDate=\"\(t.string(from: e.endDate))\" value=\"HKCategoryValueAppleStandHourStood\"/>")
        }
        for case let w as HKWorkout in try await echantillons(.workoutType(), HKQuery.predicateForSamples(withStart: tout ? .distantPast : debut, end: nil, options: .strictStartDate)) {
            ligne("<Workout workoutActivityType=\"HKWorkoutActivityType\(Self.sport(w.workoutActivityType))\" duration=\"\(w.duration / 60)\" durationUnit=\"min\" sourceName=\"\(source(w))\" startDate=\"\(t.string(from: w.startDate))\" endDate=\"\(t.string(from: w.endDate))\">")
            if w.metadata?[HKMetadataKeyIndoorWorkout] as? Bool == true { ligne("<MetadataEntry key=\"HKIndoorWorkout\" value=\"1\"/>") }
            if let q = w.metadata?[HKMetadataKeyAverageMETs] as? HKQuantity { ligne("<MetadataEntry key=\"HKAverageMETs\" value=\"\(q.doubleValue(for: HKUnit(from: "kcal/(kg*hr)"))) kcal/hr·kg\"/>") }
            if let q = w.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity { ligne("<MetadataEntry key=\"HKElevationAscended\" value=\"\(q.doubleValue(for: .meterUnit(with: .centi))) cm\"/>") }
            if let q = w.metadata?[HKMetadataKeyWeatherTemperature] as? HKQuantity { ligne("<MetadataEntry key=\"HKWeatherTemperature\" value=\"\(q.doubleValue(for: .degreeCelsius())) degC\"/>") }
            if let s = w.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity() { ligne("<WorkoutStatistics type=\"HKQuantityTypeIdentifierActiveEnergyBurned\" sum=\"\(s.doubleValue(for: .kilocalorie()))\" unit=\"kcal\"/>") }
            if let s = w.statistics(for: HKQuantityType(.stepCount))?.sumQuantity() { ligne("<WorkoutStatistics type=\"HKQuantityTypeIdentifierStepCount\" sum=\"\(s.doubleValue(for: .count()))\" unit=\"count\"/>") }
            for d in Self.distances { if let s = w.statistics(for: HKQuantityType(d))?.sumQuantity() { ligne("<WorkoutStatistics type=\"\(d.rawValue)\" sum=\"\(s.doubleValue(for: .meterUnit(with: .kilo)))\" unit=\"km\"/>"); break } }
            let bpm = HKUnit.count().unitDivided(by: .minute())
            if let s = w.statistics(for: HKQuantityType(.heartRate)), let a = s.averageQuantity(), let b = s.minimumQuantity(), let c = s.maximumQuantity() {
                ligne("<WorkoutStatistics type=\"HKQuantityTypeIdentifierHeartRate\" average=\"\(a.doubleValue(for: bpm))\" minimum=\"\(b.doubleValue(for: bpm))\" maximum=\"\(c.doubleValue(for: bpm))\" unit=\"count/min\"/>")
            }
            for d in try await trajets(w) { ligne("<Trajet d=\"\(d)\"/>") }
            ligne("</Workout>")
        }
        ligne("</HealthData>")
        return Lecture(xml: x, depuis: tout ? "2000-01-01" : j.string(from: debut))
    }

    /// Trajets GPS d'une séance, allégés à 400 points : « lat,lon,altitude ».
    private func trajets(_ w: HKWorkout) async throws -> [String] {
        var R: [String] = []
        for case let r as HKWorkoutRoute in try await echantillons(HKSeriesType.workoutRoute(), HKQuery.predicateForObjects(from: w)) {
            var P: [CLLocation] = []
            let suite = AsyncThrowingStream<[CLLocation], Error> { c in
                magasin.execute(HKWorkoutRouteQuery(route: r) { _, l, fini, e in
                    if let e { return c.finish(throwing: e) }
                    c.yield(l ?? [])
                    if fini { c.finish() }
                })
            }
            do { for try await l in suite { P.append(contentsOf: l) } } catch { continue } // un trajet illisible n'empêche pas le reste
            let pas = max(1, P.count / 400)
            let s = stride(from: 0, to: P.count, by: pas).map { i in
                String(format: "%.5f,%.5f,%.1f", locale: Locale(identifier: "en_US_POSIX"), P[i].coordinate.latitude, P[i].coordinate.longitude, P[i].altitude)
            }
            if s.count > 1 { R.append(s.joined(separator: " ")) }
        }
        return R
    }

    /// Totaux par jour calculés par Santé, qui retire elle-même les doublons entre montre et iPhone.
    private func parJour(_ m: Mesure, avant: Date) async throws -> [(Date, Double)] {
        try await withCheckedThrowingContinuation { c in
            let q = HKStatisticsCollectionQuery(quantityType: HKQuantityType(m.id), quantitySamplePredicate: HKQuery.predicateForSamples(withStart: .distantPast, end: avant, options: .strictEndDate),
                                                options: .cumulativeSum, anchorDate: Calendar.current.startOfDay(for: avant), intervalComponents: DateComponents(day: 1))
            q.initialResultsHandler = { _, r, e in
                if let e, (e as? HKError)?.code == .errorDatabaseInaccessible { return c.resume(throwing: e) }
                c.resume(returning: (r?.statistics() ?? []).compactMap { s in
                    guard s.startDate < avant, let v = s.sumQuantity()?.doubleValue(for: m.unite), v > 0 else { return nil }
                    return (s.startDate, v)
                })
            }
            magasin.execute(q)
        }
    }

    private func echantillons(_ type: HKSampleType, _ p: NSPredicate?, limite: Int = HKObjectQueryNoLimit, croissant: Bool = false) async throws -> [HKSample] {
        try await withCheckedThrowingContinuation { c in
            let tri = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: croissant || p != nil)]
            magasin.execute(HKSampleQuery(sampleType: type, predicate: p, limit: limite, sortDescriptors: tri) { _, r, e in
                if let e { // refusé ou jamais demandé : on continue sans ce type
                    if (e as? HKError)?.code == .errorDatabaseInaccessible { c.resume(throwing: e) } else { c.resume(returning: []) }
                } else { c.resume(returning: r ?? []) }
            })
        }
    }

    /// « Watch » ou « iPhone » dans la source : la page s'en sert pour ne pas compter les pas deux fois.
    private func source(_ e: HKSample) -> String {
        let p = e.sourceRevision.productType ?? ""
        let g = p.hasPrefix("Watch") ? "Apple Watch " : p.hasPrefix("iPhone") ? "iPhone " : ""
        return (g + e.sourceRevision.source.name)
            .replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
    }
    private static func phase(_ v: Int) -> String {
        let n: String
        switch HKCategoryValueSleepAnalysis(rawValue: v) {
        case .inBed: n = "InBed"
        case .awake: n = "Awake"
        case .asleepCore: n = "AsleepCore"
        case .asleepDeep: n = "AsleepDeep"
        case .asleepREM: n = "AsleepREM"
        default: n = "AsleepUnspecified"
        }
        return "HKCategoryValueSleepAnalysis" + n
    }
    private static func sport(_ t: HKWorkoutActivityType) -> String {
        switch t {
        case .traditionalStrengthTraining: return "TraditionalStrengthTraining"
        case .functionalStrengthTraining: return "FunctionalStrengthTraining"
        case .coreTraining: return "CoreTraining"
        case .walking: return "Walking"
        case .hiking: return "Hiking"
        case .running: return "Running"
        case .cycling: return "Cycling"
        case .elliptical: return "Elliptical"
        case .swimming: return "Swimming"
        case .highIntensityIntervalTraining: return "HighIntensityIntervalTraining"
        case .rowing: return "Rowing"
        case .stairClimbing, .stairs, .stepTraining: return "StairClimbing"
        case .yoga: return "Yoga"
        case .pilates: return "Pilates"
        case .cardioDance, .socialDance: return "CardioDance"
        case .soccer: return "Soccer"
        case .tennis: return "Tennis"
        case .badminton: return "Badminton"
        case .basketball: return "Basketball"
        case .boxing, .kickboxing: return "Boxing"
        case .climbing: return "Climbing"
        case .downhillSkiing, .crossCountrySkiing, .snowboarding: return "DownhillSkiing"
        case .cooldown: return "Cooldown"
        case .flexibility: return "Flexibility"
        case .jumpRope: return "JumpRope"
        default: return "Other"
        }
    }

    // MARK: essais sur simulateur
    #if DEBUG
    private var graines: Bool { ProcessInfo.processInfo.environment["SUIVI_GRAINES"] != nil }
    private var aEcrire: Set<HKSampleType> {
        graines ? [HKQuantityType(.bodyMass), HKQuantityType(.stepCount), HKQuantityType(.heartRate), HKQuantityType(.restingHeartRate), HKQuantityType(.activeEnergyBurned), HKQuantityType(.distanceWalkingRunning), HKCategoryType(.sleepAnalysis), .workoutType()] : []
    }
    /// Données inventées, écrites seulement pendant les essais automatiques.
    private func grainesSiDemande() async throws {
        guard graines, !UserDefaults.standard.bool(forKey: "graines") else { return }
        let cal = Calendar.current, jour = cal.startOfDay(for: Date()), bpm = HKUnit.count().unitDivided(by: .minute())
        func q(_ i: HKQuantityTypeIdentifier, _ u: HKUnit, _ v: Double, _ a: Date, _ b: Date) -> HKSample { HKQuantitySample(type: HKQuantityType(i), quantity: HKQuantity(unit: u, doubleValue: v), start: a, end: b) }
        var L: [HKSample] = []
        for n in 1...20 {
            let d = cal.date(byAdding: .day, value: -n, to: jour)!, m = { (x: Double) in d.addingTimeInterval(x * 60) }
            L.append(q(.stepCount, .count(), 6000, m(600), m(660)))
            L.append(q(.restingHeartRate, bpm, 60, m(480), m(480)))
            if n % 5 == 1 { L.append(q(.bodyMass, .gramUnit(with: .kilo), 80 + Double(n) / 10, m(450), m(450))) }
            var a = -40.0
            for (v, min) in [(HKCategoryValueSleepAnalysis.asleepCore, 90.0), (.asleepDeep, 60), (.asleepREM, 70), (.awake, 10), (.asleepCore, 200)] {
                L.append(HKCategorySample(type: HKCategoryType(.sleepAnalysis), value: v.rawValue, start: m(a), end: m(a + min))); a += min
            }
        }
        try await magasin.save(L)
        let s = cal.date(byAdding: .day, value: -2, to: jour)!.addingTimeInterval(18 * 3600), f = s.addingTimeInterval(2700)
        let conf = HKWorkoutConfiguration(); conf.activityType = .walking; conf.locationType = .indoor
        let b = HKWorkoutBuilder(healthStore: magasin, configuration: conf, device: nil)
        try await b.beginCollection(at: s)
        var W: [HKSample] = [q(.activeEnergyBurned, .kilocalorie(), 300, s, f), q(.distanceWalkingRunning, .meterUnit(with: .kilo), 3.6, s, f)]
        for i in 0..<45 { let t = s.addingTimeInterval(Double(i) * 60); W.append(q(.heartRate, bpm, 100 + Double(i), t, t)) }
        try await b.addSamples(W)
        try await b.addMetadata([HKMetadataKeyIndoorWorkout: true])
        try await b.endCollection(at: f)
        _ = try await b.finishWorkout()
        UserDefaults.standard.set(true, forKey: "graines")
    }
    #else
    private var aEcrire: Set<HKSampleType> { [] }
    #endif
}
