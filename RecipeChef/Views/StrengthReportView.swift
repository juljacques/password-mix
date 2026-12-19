import SwiftUI

struct StrengthReportView: View {
    @Environment(\.dismiss) private var dismiss
    let siteName: String
    let report: RecipeReport
    let secretMissing: Bool

    var body: some View {
        NavigationStack {
            List {
                Section("This site") {
                    if secretMissing {
                        Text("Enter the secret code to score this recipe.")
                            .foregroundStyle(.secondary)
                    } else {
                        checkRow("Lowercase letter", report.current.hasLowercase)
                        checkRow("Uppercase letter", report.current.hasUppercase)
                        checkRow("Number", report.current.hasNumber)
                        checkRow("Special character", report.current.hasSpecial)
                        checkRow("At least 8 characters", report.current.longEnough)
                    }
                }
                Section("100-site test") {
                    LabeledContent("Average", value: String(format: "%.2f / 4", report.average))
                    LabeledContent("Sites tested", value: "\(report.tested)")
                    Text(report.approved
                         ? "Every tested site name meets the common requirements."
                         : "Add steps until every tested site name meets the common requirements.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(siteName.isEmpty ? "Strength" : siteName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func checkRow(_ title: String, _ passed: Bool) -> some View {
        Label(title, systemImage: passed ? "checkmark.circle.fill" : "xmark.circle")
            .foregroundStyle(passed ? Color("AccentColor") : .secondary)
            .accessibilityValue(passed ? "Passed" : "Not yet")
    }
}
