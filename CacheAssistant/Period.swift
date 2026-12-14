import SwiftUI
import UserNotifications

// 经期助手: 本地记录/预测/提醒, 数据只存本机
struct PeriodRecord: Codable, Identifiable {
    var id = UUID()
    var start: Date
    var days: Int = 5
    var pain: Int = 0        // 0无 1轻 2中 3重
    var mood: String = ""
    var flow: String = "中"  // 少/中/多
}

@MainActor final class PeriodStore: ObservableObject {
    @Published var records: [PeriodRecord] = []
    private let key = "periodRecords"
    init() { load() }
    func load() {
        if let d = UserDefaults.standard.data(forKey: key),
           let r = try? JSONDecoder().decode([PeriodRecord].self, from: d) {
            records = r.sorted { $0.start > $1.start }
        }
    }
    func save() {
        if let d = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(d, forKey: key)
        }
        scheduleReminder()
    }
    var lastStart: Date? { records.first?.start }
    var cycleLength: Int {
        guard records.count >= 2 else { return 28 }
        let diffs = zip(records, records.dropFirst()).map {
            Calendar.current.dateComponents([.day], from: $1.start, to: $0.start).day ?? 28
        }.filter { $0 >= 20 && $0 <= 45 }
        return diffs.isEmpty ? 28 : diffs.reduce(0, +) / diffs.count
    }
    var nextStart: Date? {
        guard let last = lastStart else { return nil }
        var next = Calendar.current.date(byAdding: .day, value: cycleLength, to: last)!
        while next < Calendar.current.startOfDay(for: Date()) {
            next = Calendar.current.date(byAdding: .day, value: cycleLength, to: next)!
        }
        return next
    }
    var ovulation: Date? {
        nextStart.flatMap { Calendar.current.date(byAdding: .day, value: -14, to: $0) }
    }
    var daysUntilNext: Int? {
        nextStart.map { Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: $0).day ?? 0 }
    }
    func isPeriodDay(_ date: Date) -> Bool {
        let cal = Calendar.current
        return records.contains { r in
            let end = cal.date(byAdding: .day, value: r.days, to: r.start)!
            return date >= cal.startOfDay(for: r.start) && date < end
        }
    }
    func isPredictedDay(_ date: Date) -> Bool {
        guard let next = nextStart else { return false }
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: records.first?.days ?? 5, to: next)!
        return date >= cal.startOfDay(for: next) && date < end
    }
    func scheduleReminder() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        center.removePendingNotificationRequests(withIdentifiers: ["period-reminder"])
        guard let next = nextStart,
              let fire = Calendar.current.date(byAdding: .day, value: -2, to: next),
              fire > Date() else { return }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: fire)
        comps.hour = 9
        let content = UNMutableNotificationContent()
        content.title = "经期提醒 🌸"
        content.body = "文燕，预计 2 天后经期要来，提前备好用品，注意保暖休息。"
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "period-reminder", content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
    }
}

struct PeriodView: View {
    @StateObject var store = PeriodStore()
    @State private var month = Date()
    @State private var showAdd = false
    @State private var newStart = Date()
    @State private var newDays = 5
    @State private var newPain = 0
    @State private var newMood = ""
    @State private var newFlow = "中"
    let pink = Color(red: 0.96, green: 0.60, blue: 0.76)
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("经期助手 🌸").font(.system(size: 20, weight: .bold)).foregroundStyle(kInk)
                        if let d = store.daysUntilNext, let next = store.nextStart {
                            Text("距离下次还有 \(d) 天（\(fmt(next))）").font(.system(size: 13)).foregroundStyle(kSub)
                            if let ov = store.ovulation {
                                Text("预计排卵期 \(fmt(ov)) · 周期约 \(store.cycleLength) 天")
                                    .font(.system(size: 13)).foregroundStyle(kSub)
                            }
                        } else {
                            Text("记下第一次，之后自动预测").font(.system(size: 13)).foregroundStyle(kSub)
                        }
                    }
                    Spacer()
                }
                .padding(18)
                .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))

                calendar
                PrimaryButton(title: "记录经期") { showAdd = true }

                if !store.records.isEmpty {
                    SectionTitle(text: "记录")
                    GroupCard {
                        ForEach(Array(store.records.enumerated()), id: \.element.id) { i, r in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(fmt(r.start)) · \(r.days) 天").foregroundStyle(kInk)
                                    Text("流量\(r.flow) · 痛经\(["无","轻","中","重"][r.pain])\(r.mood.isEmpty ? "" : " · \(r.mood)")")
                                        .font(.system(size: 12.5)).foregroundStyle(kSub)
                                }
                                Spacer()
                                Button("删除") { store.records.removeAll { $0.id == r.id }; store.save() }
                                    .font(.system(size: 13)).foregroundStyle(.red)
                            }.padding(.horizontal, 16).frame(minHeight: 52)
                            if i < store.records.count - 1 { Divider().padding(.leading, 16) }
                        }
                    }
                }
                Text("数据只存在这台手机里，提前 2 天早上 9 点提醒。")
                    .font(.footnote).foregroundStyle(kSub)
                Color.clear.frame(height: 100)
            }.padding(16)
        }
        .background(WenYanBackground())
        .navigationTitle("经期助手")
        .sheet(isPresented: $showAdd) {
            VStack(alignment: .leading, spacing: 16) {
                Text("记录经期").font(.system(size: 20, weight: .bold))
                DatePicker("开始日期", selection: $newStart, displayedComponents: .date)
                Stepper("持续 \(newDays) 天", value: $newDays, in: 2...10)
                HStack { Text("痛经"); Spacer()
                    Picker("", selection: $newPain) {
                        ForEach(0..<4) { Text(["无","轻","中","重"][$0]).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 200)
                }
                HStack { Text("流量"); Spacer()
                    Picker("", selection: $newFlow) {
                        ForEach(["少","中","多"], id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 200)
                }
                TextField("心情（可不填）", text: $newMood)
                    .textFieldStyle(.roundedBorder)
                PrimaryButton(title: "保存") {
                    store.records.insert(PeriodRecord(start: newStart, days: newDays,
                                                      pain: newPain, mood: newMood, flow: newFlow), at: 0)
                    store.records.sort { $0.start > $1.start }
                    store.save(); showAdd = false
                }
                Spacer()
            }.padding(20).presentationDetents([.medium])
        }
    }
    func fmt(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "M月d日"; return f.string(from: d)
    }
    var calendar: some View {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: month)
        let first = cal.date(from: comps)!
        let daysInMonth = cal.range(of: .day, in: .month, for: first)!.count
        let firstWeekday = cal.component(.weekday, from: first) - 1
        let title: String = { let f = DateFormatter(); f.dateFormat = "yyyy年M月"; return f.string(from: month) }()
        return VStack(spacing: 10) {
            HStack {
                Button("‹") { month = cal.date(byAdding: .month, value: -1, to: month)! }
                    .font(.system(size: 22, weight: .bold)).foregroundStyle(pink)
                Spacer()
                Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(kInk)
                Spacer()
                Button("›") { month = cal.date(byAdding: .month, value: 1, to: month)! }
                    .font(.system(size: 22, weight: .bold)).foregroundStyle(pink)
            }
            HStack { ForEach(["日","一","二","三","四","五","六"], id: \.self) {
                Text($0).font(.system(size: 12)).foregroundStyle(kSub).frame(maxWidth: .infinity)
            } }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(0..<firstWeekday, id: \.self) { _ in Color.clear.frame(height: 38) }
                ForEach(1...daysInMonth, id: \.self) { day in
                    let date = cal.date(byAdding: .day, value: day - 1, to: first)!
                    let isPeriod = store.isPeriodDay(date)
                    let isPred = store.isPredictedDay(date)
                    let isToday = cal.isDateInToday(date)
                    Text("\(day)")
                        .font(.system(size: 15, weight: isPeriod || isToday ? .bold : .regular))
                        .foregroundStyle(isPeriod ? .white : (isPred ? pink : kInk))
                        .frame(width: 38, height: 38)
                        .background(isPeriod ? pink : (isPred ? pink.opacity(0.15) : .clear), in: Circle())
                        .overlay(Circle().stroke(isToday ? pink : .clear, lineWidth: 1.5))
                }
            }
            HStack(spacing: 16) {
                Label("经期", systemImage: "circle.fill").foregroundStyle(pink)
                Label("预测", systemImage: "circle.fill").foregroundStyle(pink.opacity(0.35))
            }.font(.system(size: 12))
        }
        .padding(16)
        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
    }
}
