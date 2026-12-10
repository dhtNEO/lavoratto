import SwiftUI

/// Warm-porcelain dropdown menu replacing stock macOS blue/grey NSPopUpButton pickers.
struct AtelierDropdown<Item: Hashable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var maxWidth: CGFloat? = .infinity

    @State private var isHovered = false

    var body: some View {
        Menu {
            ForEach(items, id: \.self) { item in
                Button {
                    selection = item
                } label: {
                    if item == selection {
                        Label(title(item), systemImage: "checkmark")
                    } else {
                        Text(title(item))
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text(title(selection))
                    .font(AtelierTheme.bodyFont(13.5))
                    .foregroundStyle(AtelierTheme.inkPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 4)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(AtelierTheme.inkSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: maxWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isHovered ? AtelierTheme.surfaceSubtle : AtelierTheme.surfaceSolid)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isHovered ? AtelierTheme.accent.opacity(0.55) : AtelierTheme.hairline, lineWidth: 0.85)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .onHover { isHovered = $0 }
    }
}

/// Optional-selection variant of `AtelierDropdown` with a "none" label.
struct AtelierOptionalDropdown<Item: Identifiable & Hashable>: View {
    let items: [Item]
    @Binding var selection: Item.ID?
    let noneTitle: String
    let title: (Item) -> String
    var maxWidth: CGFloat? = .infinity

    @State private var isHovered = false

    private var currentTitle: String {
        if let selection, let found = items.first(where: { $0.id == selection }) {
            return title(found)
        }
        return noneTitle
    }

    var body: some View {
        Menu {
            Button {
                selection = nil
            } label: {
                if selection == nil {
                    Label(noneTitle, systemImage: "checkmark")
                } else {
                    Text(noneTitle)
                }
            }

            Divider()

            ForEach(items) { item in
                Button {
                    selection = item.id
                } label: {
                    if selection == item.id {
                        Label(title(item), systemImage: "checkmark")
                    } else {
                        Text(title(item))
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text(currentTitle)
                    .font(AtelierTheme.bodyFont(13.5))
                    .foregroundStyle(selection == nil ? AtelierTheme.inkSecondary : AtelierTheme.inkPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 4)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(AtelierTheme.inkSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: maxWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isHovered ? AtelierTheme.surfaceSubtle : AtelierTheme.surfaceSolid)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isHovered ? AtelierTheme.accent.opacity(0.55) : AtelierTheme.hairline, lineWidth: 0.85)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .onHover { isHovered = $0 }
    }
}

/// Warm linen capsule segmented picker replacing stock macOS grey segmented controls.
struct AtelierSegmentedControl<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                let selected = option == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selection = option
                    }
                } label: {
                    Text(title(option))
                        .font(AtelierTheme.bodyFont(13, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? AtelierTheme.inkPrimary : AtelierTheme.inkSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule(style: .continuous)
                                .fill(selected ? AtelierTheme.surfaceSolid : Color.clear)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(selected ? AtelierTheme.hairline : Color.clear, lineWidth: 0.7)
                        )
                        .shadow(color: selected ? AtelierTheme.warmShadow : .clear, radius: 4, x: 0, y: 2)
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(AtelierTheme.surfaceSubtle)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(AtelierTheme.hairline, lineWidth: 0.75)
        )
    }
}

/// Boutique toggle row with dusty-rose pill switch and full-row hit target.
struct AtelierToggleRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                isOn.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AtelierTheme.bodyFont(13.5))
                        .foregroundStyle(AtelierTheme.inkPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(AtelierTheme.bodyFont(11.5))
                            .foregroundStyle(AtelierTheme.inkSecondary)
                    }
                }

                Spacer()

                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule(style: .continuous)
                        .fill(isOn ? AtelierTheme.accent : AtelierTheme.hairline)
                        .frame(width: 40, height: 22)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 18, height: 18)
                        .padding(2)
                        .shadow(color: Color.black.opacity(0.12), radius: 2, x: 0, y: 1)
                }
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Boutique stepper row with circular porcelain − / + controls and full hit areas.
struct AtelierStepperRow: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...200
    var step: Int = 1
    var valueFormatter: (Int) -> String = { "\($0)" }

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(AtelierTheme.bodyFont(13.5))
                .foregroundStyle(AtelierTheme.inkPrimary)

            Spacer()

            HStack(spacing: 10) {
                Button {
                    value = max(range.lowerBound, value - step)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(value <= range.lowerBound ? AtelierTheme.inkMuted : AtelierTheme.inkPrimary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AtelierTheme.surfaceSolid))
                        .overlay(Circle().strokeBorder(AtelierTheme.hairline, lineWidth: 0.85))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(value <= range.lowerBound)

                Text(valueFormatter(value))
                    .font(AtelierTheme.bodyFont(13.5, weight: .medium))
                    .foregroundStyle(AtelierTheme.inkPrimary)
                    .frame(minWidth: 52, alignment: .center)

                Button {
                    value = min(range.upperBound, value + step)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(value >= range.upperBound ? AtelierTheme.inkMuted : AtelierTheme.accent)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AtelierTheme.surfaceSolid))
                        .overlay(Circle().strokeBorder(AtelierTheme.hairline, lineWidth: 0.85))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(value >= range.upperBound)
            }
        }
        .padding(.vertical, 2)
    }
}

struct AtelierFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(AtelierTheme.bodyFont(13.5))
            .foregroundStyle(AtelierTheme.inkPrimary)
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(AtelierTheme.surfaceSolid)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(AtelierTheme.hairline, lineWidth: 0.85)
            )
    }
}

extension View {
    func atelierField() -> some View {
        modifier(AtelierFieldModifier())
    }
}
