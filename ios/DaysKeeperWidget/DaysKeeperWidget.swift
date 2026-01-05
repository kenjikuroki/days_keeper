import WidgetKit
import SwiftUI

// データモデル
struct WidgetData: Codable, Identifiable {
    var id: String { title } // 簡易的なID
    let title: String
    let days: String
    let label: String
    let isCountUp: Bool
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), title: "Title", days: "0", label: "DAYS", imagePath: nil, isCountUp: true, items: [])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = SimpleEntry(date: Date(), title: "Sample", days: "5", label: "DAYS", imagePath: nil, isCountUp: true, items: [
            WidgetData(title: "Event A", days: "3", label: "DAYS LEFT", isCountUp: false),
            WidgetData(title: "Event B", days: "10", label: "DAYS LEFT", isCountUp: false)
        ])
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let groupId = "group.com.yourname.daysKeeper"
        let userDefaults = UserDefaults(suiteName: groupId)
        
        // Single Item Data
        let title = userDefaults?.string(forKey: "title") ?? ""
        let days = userDefaults?.string(forKey: "days") ?? "0"
        let label = userDefaults?.string(forKey: "label") ?? ""
        let isCountUp = userDefaults?.bool(forKey: "isCountUp") ?? true
        
        // Image Path
        var imagePath: String? = nil
        if let filename = userDefaults?.string(forKey: "filename") {
            if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupId) {
                 let fullPath = containerURL
                    .appendingPathComponent("Library")
                    .appendingPathComponent("Caches")
                    .appendingPathComponent(filename)
                imagePath = fullPath.path
            }
        }
        
        // Multi Items Data (JSON)
        var items: [WidgetData] = []
        if let jsonString = userDefaults?.string(forKey: "items_json"),
           let data = jsonString.data(using: .utf8) {
            do {
                items = try JSONDecoder().decode([WidgetData].self, from: data)
            } catch {
                print("JSON Decode Error: \(error)")
            }
        }

        let entry = SimpleEntry(date: Date(), title: title, days: days, label: label, imagePath: imagePath, isCountUp: isCountUp, items: items)
        let timeline = Timeline(entries: [entry], policy: .atEnd)
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let title: String
    let days: String
    let label: String
    let imagePath: String?
    let isCountUp: Bool
    let items: [WidgetData]
}

struct DaysKeeperWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            LockScreenCircularView(entry: entry)
        case .accessoryRectangular:
            LockScreenRectangularView(entry: entry)
        case .systemSmall:
            HomeWidgetView(entry: entry)
        case .systemMedium, .systemLarge:
            MultiItemWidgetView(entry: entry) // New View
        default:
            HomeWidgetView(entry: entry)
        }
    }
}

// MARK: - Multi-Item Widget (Medium/Large)
struct MultiItemWidgetView: View {
    var entry: Provider.Entry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // ヘッダー: 「Upcoming / Recent」など
            Text("Upcoming & Recent")
                .font(.caption)
                .bold()
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            
            // リスト表示 (最大4件)
            ForEach(entry.items.prefix(4)) { item in
                HStack {
                    // 左側: 日数
                    ZStack {
                        Circle()
                            .fill(item.isCountUp ? Color.orange.opacity(0.2) : Color.blue.opacity(0.1)) // 色分け
                            .frame(width: 36, height: 36)
                        
                        Text(item.days)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(item.isCountUp ? .orange : .blue)
                    }
                    
                    // 右側: タイトルとラベル
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.system(size: 14, weight: .medium))
                            .lineLimit(1)
                        
                        Text(item.label)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
            }
            Spacer()
        }
        .padding()
        .containerBackground(Color(UIColor.systemBackground), for: .widget)
    }
}

// MARK: - Lock Screen (Circular)
struct LockScreenCircularView: View {
    var entry: Provider.Entry
    
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text(entry.days)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.8)
                Text(entry.isCountUp ? "DAYS" : "LEFT")
                    .font(.system(size: 7, weight: .medium))
                    .opacity(0.8)
            }
        }
    }
}

// MARK: - Lock Screen (Rectangular)
struct LockScreenRectangularView: View {
    var entry: Provider.Entry
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.headline)
                    .widgetAccentable() // allows system tint
                    .lineLimit(1)
                
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(entry.days)
                        .font(.custom("SnellRoundhand-Bold", size: 24))
                    Text(entry.label)
                        .font(.caption2)
                        .opacity(0.8)
                }
            }
            Spacer()
        }
        .containerBackground(.clear, for: .widget)
    }
}

// MARK: - Home Screen (Small)
struct HomeWidgetView: View {
    var entry: Provider.Entry
    
    var body: some View {
        ZStack {
            // 1. 背景層（画像または色）
            Group {
                if let path = entry.imagePath, let uiImage = UIImage(contentsOfFile: path) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Color(red: 30/255, green: 30/255, blue: 30/255)
                }
            }
            // 角丸設定
            .clipShape(ContainerRelativeShape())
            
            // 2. 文字を見やすくするためのオーバーレイ層
            Color.black.opacity(0.3)
                .clipShape(ContainerRelativeShape())

            // 3. テキスト層
            VStack(alignment: .leading) {
                // ★筆記体フォント（Snell Roundhand）を適用
                Text(entry.title)
                    .font(.custom("SnellRoundhand-Bold", size: 15))
                    .foregroundColor(.white)
                    .shadow(radius: 2)
                
                Text(entry.label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
                    .shadow(radius: 1)
                
                Spacer()
                
                HStack {
                    Spacer()
                    Text(entry.days)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .shadow(radius: 4)
                }
            }
            .padding()
        }
        .containerBackground(.clear, for: .widget)
    }
}

struct DaysKeeperWidget: Widget {
    let kind: String = "DaysKeeperWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            DaysKeeperWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Days Keeper")
        .description("ホーム画面やロック画面で日数を表示します")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
    }
}
