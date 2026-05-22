import SwiftUI

struct RecipePanelView: View {

    @Environment(AppStore.self) private var store

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Recipes")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            // Recipe List
            RecipeListView()

            Divider()

            // Parameter Sliders for current recipe
            RecipeParameterPanel()
                .padding(.vertical, 8)
        }
        .background(Color.fujiSidebarBackground)
        .navigationSplitViewColumnWidth(min: 220, ideal: 250)
    }
}

// MARK: - Parameter Panel

struct RecipeParameterPanel: View {

    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var bindableStore = store

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                sectionHeader("Tone")
                paramSlider("Highlights", value: $bindableStore.selectedRecipe.highlights,
                            range: -2...4)
                paramSlider("Shadows",    value: $bindableStore.selectedRecipe.shadows,
                            range: -2...4)
                paramSlider("Contrast",   value: $bindableStore.selectedRecipe.contrast,
                            range: -4...4)

                sectionHeader("Color")
                paramSlider("Color",      value: $bindableStore.selectedRecipe.color,
                            range: -4...4)
                paramSlider("Sharpness",  value: $bindableStore.selectedRecipe.sharpness,
                            range: -4...4)
                paramSlider("Clarity",    value: $bindableStore.selectedRecipe.clarity,
                            range: -5...5)

                sectionHeader("Grain")
                grainPicker
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 4)
    }

    private func paramSlider(_ label: String,
                              value: Binding<Int>,
                              range: ClosedRange<Int>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 11))
                .frame(width: 68, alignment: .leading)
                .foregroundStyle(.secondary)

            Slider(value: Binding(
                get: { Double(value.wrappedValue) },
                set: { value.wrappedValue = Int($0.rounded()) }
            ), in: Double(range.lowerBound)...Double(range.upperBound), step: 1)
            .tint(.fujiAccent)

            Text(value.wrappedValue >= 0 ? "+\(value.wrappedValue)" : "\(value.wrappedValue)")
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 3)
    }

    @ViewBuilder
    private var grainPicker: some View {
        @Bindable var bindableStore = store

        HStack(spacing: 8) {
            Text("Effect")
                .font(.system(size: 11))
                .frame(width: 68, alignment: .leading)
                .foregroundStyle(.secondary)
            Picker("", selection: $bindableStore.selectedRecipe.grain.effect) {
                ForEach(GrainEffect.allCases) { g in
                    Text(g.displayName).tag(g)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 3)

        HStack(spacing: 8) {
            Text("Size")
                .font(.system(size: 11))
                .frame(width: 68, alignment: .leading)
                .foregroundStyle(.secondary)
            Picker("", selection: $bindableStore.selectedRecipe.grain.size) {
                ForEach(GrainSize.allCases) { s in
                    Text(s.displayName).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(store.selectedRecipe.grain.effect == .off)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 3)
    }
}
