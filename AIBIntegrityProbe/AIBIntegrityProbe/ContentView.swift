import SwiftUI
import UIKit

struct ContentView: View {
    @State private var results: [CheckResult] = []
    @State private var running = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Runs public checks used around AIB Mobile 26.11.56 and reports each result. This app does not bypass those checks.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button(running ? "Running…" : "Run checks again") {
                        Task { await run() }
                    }
                    .disabled(running)
                    Button(copied ? "Copied" : "Copy report") {
                        UIPasteboard.general.string = ProbeEngine.reportText(results)
                        copied = true
                    }
                    .disabled(results.isEmpty)
                }

                ForEach(grouped, id: \.0) { group, items in
                    Section(group) {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(item.name)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(label(for: item.tripped))
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(color(for: item.tripped))
                                }
                                Text(item.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("Integrity Probe")
            .task { await run() }
        }
    }

    private var grouped: [(String, [CheckResult])] {
        var order: [String] = []
        var map: [String: [CheckResult]] = [:]
        for item in results {
            if map[item.group] == nil {
                order.append(item.group)
                map[item.group] = []
            }
            map[item.group, default: []].append(item)
        }
        return order.map { ($0, map[$0] ?? []) }
    }

    private func label(for tripped: Bool?) -> String {
        switch tripped {
        case .some(true): return "TRIP"
        case .some(false): return "OK"
        case .none: return "INFO"
        }
    }

    private func color(for tripped: Bool?) -> Color {
        switch tripped {
        case .some(true): return .red
        case .some(false): return .green
        case .none: return .secondary
        }
    }

    @MainActor
    private func run() async {
        running = true
        copied = false
        results = await ProbeEngine.run()
        running = false
    }
}
