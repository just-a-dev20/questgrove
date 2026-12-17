import SwiftUI
import WidgetKit

private let german = Locale.preferredLanguages.first?.hasPrefix("de") ?? false

private func tr(_ en: String, _ de: String) -> String { german ? de : en }

/// What the app saved last, read from the shared app group.
struct GroveEntry: TimelineEntry {
  struct Quest: Identifiable {
    let id: Int
    let text: String
    let done: Bool
  }

  let date: Date
  var streak = ""
  var streakLabel = ""
  var progress = ""
  var footer = ""
  var quests: [Quest] = []
  /// Replaces the quests before the first visit and on a new day.
  var message: String?

  static let sample = GroveEntry(
    date: Date(),
    streak: "12",
    streakLabel: tr("day streak", "Tage Serie"),
    progress: "1/3",
    footer: "Level 4",
    quests: [
      Quest(id: 0, text: tr("Walk for 20 minutes", "20 Minuten gehen"), done: true),
      Quest(id: 1, text: tr("Read ten pages", "Zehn Seiten lesen"), done: false),
      Quest(
        id: 2, text: tr("Write down three good things", "Drei gute Dinge aufschreiben"),
        done: false),
    ])
}

struct GroveProvider: TimelineProvider {
  func placeholder(in context: Context) -> GroveEntry { .sample }

  func getSnapshot(in context: Context, completion: @escaping (GroveEntry) -> Void) {
    completion(context.isPreview ? .sample : entries(now: Date())[0])
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<GroveEntry>) -> Void) {
    // The app asks for a new timeline whenever something changes.
    completion(Timeline(entries: entries(now: Date()), policy: .never))
  }

  private func entries(now: Date) -> [GroveEntry] {
    let data = UserDefaults(suiteName: "group.io.github.justadev20.questgrove")
    func text(_ key: String) -> String { data?.string(forKey: key) ?? "" }

    let footer = [text("level"), text("league")].filter { !$0.isEmpty }.joined(separator: " · ")
    let day = text("day")
    guard !day.isEmpty else {
      return [
        GroveEntry(
          date: now,
          message: tr(
            "Open Questgrove to get your first quests.",
            "Öffne Questgrove für deine ersten Quests."))
      ]
    }
    let calendar = Calendar(identifier: .gregorian)
    let format = DateFormatter()
    format.calendar = calendar
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyy-MM-dd"
    guard day == format.string(from: now),
      let midnight = calendar.date(
        byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
    else {
      return [GroveEntry(date: now, footer: footer, message: text("stale"))]
    }
    return [
      GroveEntry(
        date: now,
        streak: text("streak"),
        streakLabel: text("streakLabel"),
        progress: text("progress"),
        footer: footer,
        quests: (0..<3).compactMap { i in
          let quest = text("quest\(i)")
          return quest.isEmpty
            ? nil : GroveEntry.Quest(id: i, text: quest, done: !text("done\(i)").isEmpty)
        }),
      GroveEntry(date: midnight, footer: footer, message: text("stale")),
    ]
  }
}

private struct Palette {
  let surface, ink, dim, sprout, blossom: Color

  init(_ scheme: ColorScheme) {
    func rgb(_ hex: UInt32) -> Color {
      Color(
        .sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
        blue: Double(hex & 0xFF) / 255)
    }
    let dark = scheme == .dark
    surface = rgb(dark ? 0x15201A : 0xFFFFFF)
    ink = rgb(dark ? 0xF0F4E9 : 0x17231B)
    dim = rgb(dark ? 0x9AAEA1 : 0x56665B)
    sprout = rgb(dark ? 0xB7E261 : 0x3F7A1B)
    blossom = rgb(dark ? 0xFF9F85 : 0xC04A2E)
  }
}

/// The brand mark, drawn on a 100 by 100 grid.
private struct Sprout: View {
  let leaf, blossom: Color

  var body: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 100, y: size.height / 100)
      var stem = Path()
      stem.move(to: CGPoint(x: 50, y: 94))
      stem.addQuadCurve(to: CGPoint(x: 55, y: 34), control: CGPoint(x: 47, y: 62))
      context.stroke(stem, with: .color(leaf), style: StrokeStyle(lineWidth: 9, lineCap: .round))
      var leaves = Path()
      leaves.move(to: CGPoint(x: 50, y: 68))
      leaves.addCurve(
        to: CGPoint(x: 6, y: 34), control1: CGPoint(x: 40, y: 38), control2: CGPoint(x: 22, y: 32))
      leaves.addCurve(
        to: CGPoint(x: 50, y: 68), control1: CGPoint(x: 10, y: 56), control2: CGPoint(x: 26, y: 70))
      leaves.move(to: CGPoint(x: 52, y: 58))
      leaves.addCurve(
        to: CGPoint(x: 94, y: 40), control1: CGPoint(x: 60, y: 40), control2: CGPoint(x: 76, y: 34))
      leaves.addCurve(
        to: CGPoint(x: 52, y: 58), control1: CGPoint(x: 88, y: 58), control2: CGPoint(x: 72, y: 66))
      context.fill(leaves, with: .color(leaf))
      context.fill(
        Path(ellipseIn: CGRect(x: 43, y: 6, width: 26, height: 26)), with: .color(blossom))
    }
    .accessibilityHidden(true)
  }
}

struct GroveWidgetView: View {
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var scheme
  let entry: GroveEntry

  var body: some View {
    let colors = Palette(scheme)
    switch family {
    case .accessoryRectangular:
      lockScreen.widgetBackground(.clear)
    default:
      homeScreen(colors).widgetBackground(colors.surface)
    }
  }

  private var title: String {
    entry.message == nil ? "\(entry.streak) \(entry.streakLabel)" : "Questgrove"
  }

  private var lockScreen: some View {
    VStack(alignment: .leading, spacing: 1) {
      Text([title, entry.progress].filter { !$0.isEmpty }.joined(separator: " · "))
        .font(.headline)
        .lineLimit(1)
      Text(entry.message ?? entry.quests.first { !$0.done }?.text ?? tr("All done", "Alles geschafft"))
        .font(.caption)
        .lineLimit(2)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func homeScreen(_ colors: Palette) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        Sprout(leaf: colors.sprout, blossom: colors.blossom).frame(width: 20, height: 20)
        Text(title)
          .foregroundStyle(colors.ink)
          .lineLimit(1)
          .minimumScaleFactor(0.75)
        Spacer(minLength: 0)
        Text(entry.progress).foregroundStyle(colors.sprout)
      }
      .font(.system(size: 14, weight: .bold))
      Spacer(minLength: 0)
      if let message = entry.message {
        Text(message).font(.system(size: 14)).foregroundStyle(colors.ink)
      }
      ForEach(entry.quests) { quest in
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Image(systemName: quest.done ? "checkmark.circle.fill" : "circle")
            .foregroundStyle(quest.done ? colors.sprout : colors.dim)
            .accessibilityLabel(quest.done ? tr("Done", "Erledigt") : tr("Open", "Offen"))
          Text(quest.text)
            .foregroundStyle(quest.done ? colors.dim : colors.ink)
            .lineLimit(1)
        }
        .font(.system(size: 13))
      }
      Spacer(minLength: 0)
      Text(entry.footer).font(.system(size: 12)).foregroundStyle(colors.dim).lineLimit(1)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}

extension View {
  @ViewBuilder
  fileprivate func widgetBackground(_ color: Color) -> some View {
    if #available(iOS 17, *) {
      containerBackground(color, for: .widget)
    } else {
      padding().background(color)
    }
  }
}

@main
struct GroveWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "GroveWidget", provider: GroveProvider()) {
      GroveWidgetView(entry: $0)
    }
    .configurationDisplayName("Questgrove")
    .description(
      tr(
        "Today's quests, your streak and your level.",
        "Die Quests von heute, deine Serie und dein Level.")
    )
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
  }
}
