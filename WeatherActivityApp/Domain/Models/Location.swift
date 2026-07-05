import Foundation

struct Location: Identifiable, Equatable {
    let id: UUID
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String
    let admin1: String?     // state

    init(id: UUID = UUID(), name: String, latitude: Double, longitude: Double, country: String, admin1: String? = nil) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.country = country
        self.admin1 = admin1
    }

    var displayName: String {
        [name, admin1, country].compactMap { $0 }.joined(separator: ", ")
    }
}
