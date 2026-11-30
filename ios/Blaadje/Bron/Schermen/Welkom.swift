import SwiftUI

/// Het eerste scherm. Een trainer logt in voordat hij begint; een ouder volgt
/// met de link van de trainer.
struct Welkom: View {
    @Environment(Account.self) private var account
    @Environment(TeamAbonnement.self) private var abonnement
    /// Bij iemand die al volgt, op de tab Trainer: de knop om te volgen is dan overbodig.
    var volgtAl = false
    @State private var inloggen = false
    @State private var linkPlakken = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Blaadje").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Text("Wissels, speeltijd en wie wat regelt, voor je jeugdteam.")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 48)

                blok(
                    "Trainer",
                    "Log in met je e-mailadres. Probeer vier wedstrijden, daarna koop je het seizoen voor je team"
                        + (abonnement.prijs.map { " voor \($0)." } ?? ".")
                ) {
                    Button(account.fase == .uit ? "Ik ben trainer" : "Verder met inloggen") { inloggen = true }
                        .buttonStyle(HoofdKnop())
                }
                if !volgtAl {
                    blok("Ouder", "Volg je kind met de link van de trainer.") {
                        Button("Ik volg een team") { linkPlakken = true }.buttonStyle(TweedeKnop())
                    }
                }

                Link("Privacyverklaring", destination: URL(string: "https://blaadje.app/privacy")!)
                    .font(.footnote)
            }
            .multilineTextAlignment(.center)
            .padding(16)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $inloggen) { Inloggen() }
        .sheet(isPresented: $linkPlakken) { LinkPlakken() }
        .task { await abonnement.ververs() }
    }

    private func blok(_ titel: String, _ uitleg: String, @ViewBuilder knop: () -> some View) -> some View {
        VStack(spacing: 12) {
            Text(titel).font(.title3.bold())
            Text(uitleg).font(.subheadline).foregroundStyle(.secondary)
            knop()
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}
