import SwiftUI

struct StepBuilderView: View {
    @Environment(\.dismiss) private var dismiss
    var onAdd: (RecipeStep) -> Void

    @State private var kind: Kind = .choose
    @State private var selector: FindStep.Selector?
    @State private var target: FindStep.Target?
    @State private var source: FindStep.Source?
    @State private var reverse = false
    @State private var shift: FindStep.Shift = .none
    @State private var transform: FindStep.Transform = .none
    @State private var capitalize = false
    @State private var characters = ""

    private enum Kind { case choose, find, characters }

    var body: some View {
        NavigationStack {
            Form {
                switch kind {
                case .choose:
                    Section("Start a step") {
                        Button("Find letters or a count") { kind = .find }
                        Button("Enter secret code") {
                            onAdd(.secret)
                            dismiss()
                        }
                        Button("Enter characters") { kind = .characters }
                    }
                case .characters:
                    Section("Characters saved in the mixing rules") {
                        TextField("Phrase or symbols", text: $characters)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                case .find:
                    findForm
                }
            }
            .navigationTitle("Add step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { add() }
                        .disabled(!canAdd)
                }
            }
        }
    }

    @ViewBuilder
    private var findForm: some View {
        Section {
            Text(previewSentence)
                .font(.body)
                .foregroundStyle(.primary)
        } header: {
            Text("Step")
        }

        Section("Find") {
            Picker("Find", selection: $selector) {
                Text("Choose").tag(Optional<FindStep.Selector>.none)
                ForEach(FindStep.Selector.allCases) { item in
                    Text(label(for: item)).tag(Optional(item))
                }
            }
            Picker("Letters", selection: $target) {
                Text("Choose").tag(Optional<FindStep.Target>.none)
                ForEach(FindStep.Target.allCases) { item in
                    Text(item.plural).tag(Optional(item))
                }
            }
            Picker("From", selection: $source) {
                Text("Choose").tag(Optional<FindStep.Source>.none)
                ForEach(FindStep.Source.allCases) { item in
                    Text(item.label).tag(Optional(item))
                }
            }
        }

        if selector != nil, target != nil, source != nil {
            Section("Then") {
                if selector?.isPlural == true {
                    Toggle("Reverse order", isOn: $reverse)
                }
                Picker("Shift letters", selection: $shift) {
                    Text("Keep").tag(FindStep.Shift.none)
                    Text("Advance (a becomes b)").tag(FindStep.Shift.advance)
                    Text("Decrement (b becomes a)").tag(FindStep.Shift.decrement)
                }
                Picker("Change into", selection: $transform) {
                    Text("Keep characters").tag(FindStep.Transform.none)
                    Text("Alphabet position").tag(FindStep.Transform.alphabetPosition)
                    Text("Keyboard neighbor, left").tag(FindStep.Transform.keyboardLeft)
                    Text("Keyboard neighbor, right").tag(FindStep.Transform.keyboardRight)
                    if selector == .count {
                        Text("Special character").tag(FindStep.Transform.specialCharacter)
                    }
                }
                Toggle("Capitalize", isOn: $capitalize)
            }
        }
    }

    private var canAdd: Bool {
        switch kind {
        case .choose: return false
        case .characters: return !characters.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .find: return selector != nil && target != nil && source != nil
        }
    }

    private var previewSentence: String {
        guard let selector, let target, let source else {
            return "Choose what to find, and where."
        }
        return draft(selector: selector, target: target, source: source).sentence
    }

    private func draft(selector: FindStep.Selector, target: FindStep.Target, source: FindStep.Source) -> FindStep {
        var step = FindStep(selector: selector, target: target, source: source)
        step.reverse = reverse && selector.isPlural
        step.shift = shift
        step.transform = (transform == .specialCharacter && selector != .count) ? .none : transform
        step.capitalize = capitalize
        return step
    }

    private func add() {
        switch kind {
        case .characters:
            onAdd(.characters(characters))
        case .find:
            guard let selector, let target, let source else { return }
            onAdd(.find(draft(selector: selector, target: target, source: source)))
        case .choose:
            return
        }
        dismiss()
    }

    private func label(for selector: FindStep.Selector) -> String {
        switch selector {
        case .first: return "The first"
        case .second: return "The second"
        case .third: return "The third"
        case .last: return "The last"
        case .firstTwo: return "The first two"
        case .firstThree: return "The first three"
        case .lastTwo: return "The last two"
        case .lastThree: return "The last three"
        case .every: return "Every"
        case .count: return "The number of"
        }
    }
}
