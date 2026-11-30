import SwiftUI

/// Na de proef, bij een nieuwe wedstrijd: het seizoen voor dit team.
struct Koopblad: View {
    @Environment(Account.self) private var account
    @Environment(TeamAbonnement.self) private var abonnement
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(abonnement.stand()).font(.headline)
                    Text("Met het teamseizoen begin je weer nieuwe wedstrijden, tot en met 31 juli. Alle ouders volgen gratis mee.")
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button {
                        Task {
                            await abonnement.koop(team: account.huidigTeam ?? "")
                            if abonnement.gekocht() { dismiss() }
                        }
                    } label: {
                        Text("Koop dit seizoen" + (abonnement.prijs.map { " · \($0)" } ?? "")).bold()
                    }
                    .disabled(abonnement.bezig || abonnement.prijs == nil)
                    Button("Herstel een aankoop") {
                        Task {
                            await abonnement.herstel()
                            if abonnement.gekocht() { dismiss() }
                        }
                    }
                    .disabled(abonnement.bezig)
                } footer: {
                    Text(abonnement.melding
                        ?? (abonnement.prijs == nil ? "Kopen lukt nu niet. Heb je bereik?" : "Eén keer betalen voor het hele team. Het verlengt niet vanzelf."))
                }
                Section {
                    Link("Privacyverklaring", destination: URL(string: "https://blaadje.app/privacy")!)
                }
            }
            .navigationTitle("Teamseizoen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Sluit") { dismiss() } } }
            .task { await abonnement.ververs() }
        }
    }
}
