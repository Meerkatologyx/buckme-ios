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
struct PayeeScreen: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Pay Someone") { m.back() }
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Who are you paying?")
                        .font(BM.font(14, .semibold))
                        .foregroundColor(BM.label)
                        .padding(.leading, 4)
                    VStack(spacing: 0) {
                        ForEach(Array(PEOPLE.enumerated()), id: \.element.id) { i, p in
                            if i > 0 { Rectangle().fill(BM.hair).frame(height: 1).padding(.leading, 70) }
                            Button { m.choosePayee(p) } label: {
                                HStack(spacing: 12) {
                                    PersonPhoto(person: p, size: 44)
                                    Text(p.name).font(BM.font(17, .semibold)).foregroundColor(BM.ink)
                                    Spacer()
                                    Icon(svg: Icons.chevronRight, color: BM.gray, lineWidth: 2.2, size: 16)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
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
