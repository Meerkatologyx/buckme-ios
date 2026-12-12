import Foundation

/// Someone you can pay from Checking (Pay Someone).
struct Person: Identifiable, Equatable {
    let name: String
    /// Image set name in Assets.xcassets (a square photo cropped around the head).
    let image: String
    var id: String { name }
}

/// The people listed on the Pay Someone screen, in this order.
/// To add someone: add a "Person<Name>.imageset" to Assets.xcassets and a line here.
let PEOPLE: [Person] = [
    Person(name: "Isaac", image: "PersonIsaac"),
    Person(name: "Cal", image: "PersonCal"),
    Person(name: "Donnie", image: "PersonDonnie"),
    Person(name: "Kenton", image: "PersonKenton"),
    Person(name: "Brian", image: "PersonBrian"),
]
