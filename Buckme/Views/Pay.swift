import SwiftUI

/// A person's round photo (falls back to their initial if the image is missing).
struct PersonPhoto: View {
    let person: Person
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            if let ui = UIImage(named: person.image) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Color(hex: "EFE8FD")
                Text(String(person.name.prefix(1)))
                    .font(BM.font(size * 0.42, .bold))
                    .foregroundColor(BM.purple)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.black.opacity(0.06), lineWidth: 1))
    }
}

/// Pay Someone: pick who to pay, then the amount screen opens.
/// Laid out like a phone contact list: alphabetical letter headers, one rounded card per person.
struct PayeeScreen: View {
    @EnvironmentObject var m: AppModel

    /// People grouped by first letter, A to Z.
    private var sections: [(letter: String, people: [Person])] {
        let sorted = PEOPLE.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        var out: [(letter: String, people: [Person])] = []
        for p in sorted {
            let letter = String(p.name.prefix(1)).uppercased()
            if out.last?.letter == letter { out[out.count - 1].people.append(p) } else { out.append((letter, [p])) }
        }
        return out
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Pay Someone") { m.back() }
            ScrollView(showsIndicators: true) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(sections, id: \.letter) { section in
                        Text(section.letter)
                            .font(BM.font(16, .medium))
                            .foregroundColor(BM.label)
                            .padding(.leading, 12)
                            .padding(.top, section.letter == sections.first?.letter ? 4 : 14)
                            .padding(.bottom, 2)
                        ForEach(section.people) { p in
                            Button { m.choosePayee(p) } label: {
                                HStack(spacing: 12) {
                                    PersonPhoto(person: p, size: 40)
                                        .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                                        .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
                                    Text(p.name)
                                        .font(BM.font(18, .medium))
                                        .foregroundColor(BM.ink)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 12)
                                .frame(height: 60)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(ContactRowStyle())
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            BottomSheet {
                Text("Paying from Checking · \(Fmt.money(m.account.checking))")
                    .font(BM.font(13))
                    .foregroundColor(Color(hex: "5F5C66"))
                    .frame(maxWidth: .infinity)
                Button("Cancel") { m.back() }.buttonStyle(BMButtonStyle(primary: false))
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }
}

/// A contact card: soft white rounded box with a thin border that darkens while pressed.
struct ContactRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(hex: pressed ? "F1F0F4" : "F9F9FB")))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(pressed ? Color(hex: "8D8B95") : Color(hex: "D6D5DC"), lineWidth: pressed ? 1.5 : 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
            .scaleEffect(pressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}
