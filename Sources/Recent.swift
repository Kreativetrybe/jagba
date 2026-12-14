import SwiftUI

/// A video you downloaded from, kept so you can load it again after the
/// browser tab is gone. JAGBA keeps the last five.
struct RecentVideo: Codable, Identifiable, Equatable {
    var link: String
    var title: String
    var site: String
    var start: Double?
    var end: Double?
    var date: Date

    var id: String { link }
    var clip: (start: Double, end: Double)? { start.flatMap { s in end.map { (s, $0) } } }

    var detail: String {
        var parts = [site]
        if let clip { parts.append("Clip \(TimeFormat.format(clip.start, tenths: false))–\(TimeFormat.format(clip.end, tenths: false))") }
        parts.append(date.formatted(.relative(presentation: .named)))
        return parts.joined(separator: " · ")
    }
}

enum RecentStore {
    static let limit = 5
    private static let key = "recentVideos"

    static func load() -> [RecentVideo] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([RecentVideo].self, from: data) else { return [] }
        return Array(list.prefix(limit))
    }

    static func save(_ list: [RecentVideo]) {
        if let data = try? JSONEncoder().encode(Array(list.prefix(limit))) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

/// "Recent": the last five videos, each one click from being loaded again.
struct RecentList: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var tools: Tools

    var body: some View {
        if !model.recent.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Recent").labelStyle()
                    Spacer()
                    Button("Clear") { model.clearRecent() }
                        .buttonStyle(QuietButtonStyle())
                        .font(.system(size: 12))
                }
                .padding(.bottom, 6)
                ForEach(model.recent) { item in
                    VStack(spacing: 0) {
                        Rectangle().fill(Theme.line).frame(height: 1)
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).font(.system(size: 13.5)).foregroundStyle(Theme.boneBright)
                                    .lineLimit(1).truncationMode(.tail)
                                Text(item.detail).font(.system(size: 12)).foregroundStyle(Theme.muted).lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Button("Load again") { Task { await model.reopen(item.link, clip: item.clip) } }
                                .buttonStyle(SecondaryButtonStyle(small: true))
                                .disabled(model.loading || !tools.ready)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                        .help(item.link)
                    }
                }
            }
        }
    }
}
