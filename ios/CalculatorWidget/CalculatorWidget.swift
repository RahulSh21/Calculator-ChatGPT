import SwiftUI
import WidgetKit

private struct CalculatorEntry: TimelineEntry {
    let date: Date
}

private struct CalculatorProvider: TimelineProvider {
    func placeholder(in context: Context) -> CalculatorEntry {
        CalculatorEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (CalculatorEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CalculatorEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

private struct CalculatorWidgetView: View {
    private var launchURL: URL? {
        guard let bundleID = Bundle.main.bundleIdentifier,
              bundleID.hasSuffix(".calculatorwidget") else { return nil }
        let scheme = bundleID.dropLast(".calculatorwidget".count)
        return URL(string: "\(scheme):///")
    }

    private var tile: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "plus.forwardslash.minus")
                .font(.title2)
                .accessibilityHidden(true)
            Text("Calculator")
                .font(.headline)
            Text("+ − × ÷")
                .font(.callout)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(launchURL)
    }

    var body: some View {
        if #available(iOS 17.0, *) {
            tile.containerBackground(.fill.tertiary, for: .widget)
        } else {
            tile.padding()
        }
    }
}

@main
struct CalculatorHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Calculator", provider: CalculatorProvider()) { _ in
            CalculatorWidgetView()
        }
        .configurationDisplayName("Calculator")
        .description("Open Calculator from your Home Screen.")
        .supportedFamilies([.systemSmall])
    }
}
