//
//  HabitCardView.swift
//  Productive - High-Responsiveness Semantic Cupertino Habit Row
//  120Hz Tactile Spring Controls, Clean Chevron-Free Alignment, Custom Smooth Progress Track,
//  Subtasks, Rollover Quotas, Quit Abstinence, Daily Limit Gauges & Reps Steppers
//

import SwiftUI

public struct HabitCardView: View {
    @EnvironmentObject var habitStore: HabitStore
    public let habit: Habit
    public var dateKey: String = ""
    public var onOpenDetail: (() -> Void)? = nil
    public var onOpenTimer: (() -> Void)? = nil
    public var onEditHabit: (() -> Void)? = nil
    public var onLogNote: (() -> Void)? = nil
    
    private var activeDateKey: String {
        dateKey.isEmpty ? habitStore.todayKey : dateKey
    }
    
    private var activeDate: Date {
        Habit.isoDateFormatter.date(from: activeDateKey) ?? Date()
    }
    
    private var liveHabit: Habit {
        habitStore.habits.first(where: { $0.id == habit.id }) ?? habit
    }
    
    private var isCompleted: Bool {
        liveHabit.isCompleted(on: activeDateKey)
    }
    
    private var isSkipped: Bool {
        liveHabit.isSkipped(on: activeDateKey)
    }
    
    private var isLockedMissed: Bool {
        habitStore.isLockedByStrictMode(liveHabit, on: activeDateKey)
    }
    
    private var currentAmount: Double {
        liveHabit.amount(on: activeDateKey)
    }
    
    private var effectiveTarget: Double {
        habitStore.effectiveTargetAmount(for: liveHabit, on: activeDateKey)
    }
    
    private var rolloverExtra: Double {
        habitStore.rolloverBonus(for: liveHabit, on: activeDateKey)
    }
    
    private var currentReps: Int {
        liveHabit.reps(on: activeDateKey)
    }
    
    private var accentColor: Color {
        Color(hex: liveHabit.colorHex)
    }
    
    public init(
        habit: Habit,
        dateKey: String = "",
        onOpenDetail: (() -> Void)? = nil,
        onOpenTimer: (() -> Void)? = nil,
        onEditHabit: (() -> Void)? = nil,
        onLogNote: (() -> Void)? = nil
    ) {
        self.habit = habit
        self.dateKey = dateKey
        self.onOpenDetail = onOpenDetail
        self.onOpenTimer = onOpenTimer
        self.onEditHabit = onEditHabit
        self.onLogNote = onLogNote
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top Row: Tappable Icon + Title Area (Opens Overview) & Dedicated Instant Check Ring
            HStack(alignment: .center, spacing: 12) {
                Button {
                    habitStore.triggerHaptic(.light)
                    onOpenDetail?()
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [accentColor, accentColor.opacity(0.78)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 42, height: 42)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 0.7)
                                )
                            
                            Image(systemName: liveHabit.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .symbolEffect(.bounce, value: isCompleted)
                        }
                        .frame(width: 42, height: 42)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 5) {
                                Text(liveHabit.name)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(isCompleted || isSkipped ? .secondary : .primary)
                                    .strikethrough(isCompleted && liveHabit.polarity == .build)
                                    .lineLimit(1)
                                
                                if let mood = liveHabit.mood(on: activeDateKey) {
                                    Text(mood.emoji)
                                        .font(.caption)
                                }
                                if !liveHabit.note(on: activeDateKey).isEmpty {
                                    Image(systemName: "note.text")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            // Metadata Pills (Wrapping layout prevents horizontal overflow/clipping inside List rows)
                            WrappingHStack(horizontalSpacing: 5, verticalSpacing: 4) {
                                if liveHabit.polarity == .quit {
                                    metadataPill(icon: "hand.raised.fill", text: "Quit", color: .pink)
                                } else if liveHabit.polarity == .limit {
                                    metadataPill(icon: "gauge.with.dots.needle.33percent", text: "Max \(Int(liveHabit.targetAmount)) \(liveHabit.unit)", color: .purple)
                                } else if liveHabit.frequency.isPeriodic {
                                    let done = liveHabit.periodicCompletedCount(on: activeDate)
                                    let target = liveHabit.periodicTargetCount
                                    let unitText = liveHabit.frequency.isWeeklyPeriodic ? "this wk" : "this mo"
                                    if done >= target {
                                        metadataPill(icon: "checkmark.seal.fill", text: "\(done)/\(target) \(unitText) ✓", color: .green)
                                    } else {
                                        metadataPill(icon: "calendar.badge.clock", text: "\(done)/\(target) \(unitText)", color: accentColor)
                                    }
                                } else if liveHabit.frequency == .atLeastOnceEvery2Days || liveHabit.frequency == .every2Days {
                                    let hasRecordToday = liveHabit.history[activeDateKey]?.isCompleted == true
                                    let calendar = Calendar.current
                                    let yesterday = calendar.date(byAdding: .day, value: -1, to: activeDate) ?? activeDate
                                    let yesterdayKey = Habit.isoDateFormatter.string(from: yesterday)
                                    let isDoneYesterday = liveHabit.history[yesterdayKey]?.isCompleted == true
                                    
                                    if hasRecordToday {
                                        metadataPill(icon: "checkmark.seal.fill", text: "Done (Day 1/2) ✓", color: .green)
                                    } else if isDoneYesterday {
                                        metadataPill(icon: "shield.lefthalf.filled", text: "Fulfilled (Day 2/2) ✓", color: .blue)
                                    } else {
                                        metadataPill(icon: "exclamationmark.circle.fill", text: "Due (2-day rule)", color: .orange)
                                    }
                                } else {
                                    Text(liveHabit.repeatLabel.uppercased())
                                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2.5)
                                        .background(Color.primary.opacity(0.06), in: Capsule())
                                        .lineLimit(1)
                                }
                                
                                if isSkipped {
                                    metadataPill(
                                        icon: "snowflake",
                                        text: liveHabit.history[activeDateKey]?.usedFreezeShield == true ? "Frozen" : "Skipped",
                                        color: .cyan
                                    )
                                } else if !liveHabit.subtasks.isEmpty {
                                    let doneCount = liveHabit.history[activeDateKey]?.completedSubtaskIds.count ?? 0
                                    let totalCount = liveHabit.subtasks.count
                                    metadataPill(
                                        icon: "checkmark.square",
                                        text: "\(doneCount)/\(totalCount)",
                                        color: isCompleted ? .green : accentColor
                                    )
                                } else if rolloverExtra > 0 {
                                    metadataPill(
                                        icon: "arrow.triangle.2.circlepath",
                                        text: "+\(Int(rolloverExtra)) rollover",
                                        color: .purple
                                    )
                                }
                                
                                if !liveHabit.tags.isEmpty {
                                    ForEach(Array(liveHabit.tags.enumerated()), id: \.offset) { _, tag in
                                        let clean = tag.trimmingCharacters(in: .whitespacesAndNewlines.union(.init(charactersIn: "#")))
                                        if !clean.isEmpty {
                                            metadataPill(icon: "tag.fill", text: clean, color: accentColor)
                                        }
                                    }
                                }
                                
                                HStack(spacing: 2) {
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(liveHabit.streakDisplay)
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                        .contentTransition(.numericText())
                                }
                                .foregroundStyle(liveHabit.streak > 0 ? .orange : .secondary)
                                .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.98))
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Dedicated Instant Checkmark / Lock Ring (Chevron removed for clean HTML parity)
                if isLockedMissed {
                    Image(systemName: "lock.fill")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(width: 34, height: 34)
                        .background(.red.opacity(0.12), in: Circle())
                } else {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            habitStore.toggleHabit(id: habit.id, on: activeDateKey)
                        }
                    } label: {
                        ZStack {
                            if isCompleted {
                                Circle()
                                    .fill(Color.green.gradient)
                                    .frame(width: 32, height: 32)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundStyle(.white)
                            } else if isSkipped {
                                Circle()
                                    .fill(Color.cyan.opacity(0.2))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "forward.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.cyan)
                            } else {
                                Circle()
                                    .stroke(Color.secondary.opacity(0.38), lineWidth: 2.2)
                                    .frame(width: 30, height: 30)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .contentShape(Circle())
                    }
                    .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.86))
                    .frame(width: 34, height: 34)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Subtasks Checklist with Live Proportional Progress Bar
            if !liveHabit.subtasks.isEmpty && !isSkipped {
                let totalSubs = liveHabit.subtasks.count
                let doneSubsCount = liveHabit.history[activeDateKey]?.completedSubtaskIds.count ?? 0
                let fraction = totalSubs > 0 ? (Double(doneSubsCount) / Double(totalSubs)) : 0.0
                let pct = Int(round(fraction * 100))
                
                VStack(alignment: .leading, spacing: 6) {
                    // Fractional Progress Text & Smooth Progress Bar
                    HStack(spacing: 8) {
                        Text("\(doneSubsCount) of \(totalSubs) steps done")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(isCompleted ? Color.green : Color.secondary)
                        
                        Spacer()
                        
                        Text("\(pct)%")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundStyle(isCompleted ? Color.green : accentColor)
                            .contentTransition(.numericText())
                    }
                    .padding(.leading, 54)
                    .padding(.trailing, 4)
                    
                    smoothProgressTrack(fraction: fraction, color: isCompleted ? Color.green : accentColor)
                        .frame(height: 5.5)
                        .padding(.leading, 54)
                        .padding(.trailing, 4)
                        .padding(.bottom, 2)
                    
                    // Checklist Items
                    ForEach(liveHabit.subtasks) { subtask in
                        let subDone = liveHabit.history[activeDateKey]?.completedSubtaskIds.contains(subtask.id) ?? false
                        Button {
                            withAnimation(.snappy(duration: 0.18)) {
                                habitStore.toggleSubtask(habitId: liveHabit.id, subtaskId: subtask.id, on: activeDateKey)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: subDone ? "checkmark.square.fill" : "square")
                                    .font(.caption)
                                    .foregroundStyle(subDone ? accentColor : .secondary)
                                Text(subtask.title)
                                    .font(.caption)
                                    .strikethrough(subDone)
                                    .foregroundStyle(subDone ? .secondary : .primary)
                                Spacer()
                            }
                            .padding(.leading, 54)
                            .padding(.vertical, 1)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.97))
                    }
                }
                .padding(.top, 2)
            }
            
            // Polarity & Tracking Mode Interactive Controls
            if liveHabit.polarity == .quit {
                quitControlsRow
            } else if liveHabit.polarity == .limit {
                limitControlsRow
            } else if liveHabit.trackingType == .amount {
                amountControlsRow
            } else if liveHabit.trackingType == .reps {
                repsControlsRow
            } else if liveHabit.trackingType == .timer {
                timerControlsRow
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .alignmentGuide(.listRowSeparatorLeading) { d in
            d[.leading] + 54
        }
        .opacity(isSkipped ? 0.72 : 1.0)
    }
    
    // MARK: - Compact Metadata Pill (Avoids SwiftUI List's default Label column spacing)
    
    private func metadataPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2.5)
        .background(color.opacity(0.12), in: Capsule())
    }
    
    // MARK: - Smooth Capsule Progress Track
    
    private func smoothProgressTrack(fraction: Double, color: Color) -> some View {
        GeometryReader { geo in
            let clamped = min(1.0, max(0.0, fraction))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: 5.5)
                
                Capsule()
                    .fill(color.gradient)
                    .frame(width: max(clamped > 0 ? 6 : 0, geo.size.width * clamped), height: 5.5)
                    .animation(.snappy(duration: 0.24), value: clamped)
            }
        }
        .frame(height: 5.5)
    }
    
    // MARK: - Mode Subviews
    
    private var quitControlsRow: some View {
        let daysClean = max(habit.streak, Calendar.current.dateComponents([.day], from: habit.abstainedSince ?? habit.createdAt, to: Date()).day ?? 0)
        let slipsToday = habit.history[activeDateKey]?.slipCount ?? 0
        
        return HStack {
            Text(slipsToday > 0 ? "Slipped \(slipsToday)x on this date" : "\(daysClean)d clean abstinence")
                .font(.caption.weight(.semibold))
                .foregroundStyle(slipsToday > 0 ? .red : .green)
            
            Spacer()
            
            Button {
                habitStore.logQuitSlip(id: habit.id, on: activeDateKey)
            } label: {
                Text("Log Slip")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.red)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(.red.opacity(0.14), in: Capsule())
            }
            .buttonStyle(TactileScaleButtonStyle())
        }
        .padding(.leading, 54)
    }
    
    private var limitControlsRow: some View {
        let ratio = min(1.0, currentAmount / max(1, habit.targetAmount))
        let overBudget = currentAmount > habit.targetAmount
        let barColor: Color = overBudget ? .red : (ratio > 0.75 ? .orange : .green)
        
        return VStack(spacing: 5) {
            HStack {
                Text("\(Int(currentAmount)) / \(Int(habit.targetAmount)) \(habit.unit) cap")
                    .font(.caption.weight(.semibold))
                    .contentTransition(.numericText())
                    .foregroundStyle(overBudget ? .red : .secondary)
                Spacer()
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        habitStore.incrementAmount(id: habit.id, step: max(1, habit.stepAmount), on: activeDateKey)
                    }
                } label: {
                    Text("+\(Int(max(1, habit.stepAmount))) \(habit.unit)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.08), in: Capsule())
                }
                .buttonStyle(TactileScaleButtonStyle())
            }
            smoothProgressTrack(fraction: ratio, color: barColor)
        }
        .padding(.leading, 54)
    }
    
    private var amountControlsRow: some View {
        let pct = min(1.0, currentAmount / max(1, effectiveTarget))
        
        return VStack(spacing: 6) {
            HStack(alignment: .center) {
                Text("\(Int(currentAmount)) / \(Int(effectiveTarget)) \(habit.unit)")
                    .font(.caption.weight(.semibold))
                    .contentTransition(.numericText())
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(pct * 100))%")
                    .font(.caption.weight(.heavy))
                    .contentTransition(.numericText())
                    .foregroundStyle(accentColor)
            }
            
            smoothProgressTrack(fraction: pct, color: accentColor)
            
            if !isCompleted && !isLockedMissed {
                HStack(spacing: 7) {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            habitStore.incrementAmount(id: habit.id, step: habit.stepAmount, on: activeDateKey)
                        }
                    } label: {
                        Text("+\(Int(habit.stepAmount)) \(habit.unit)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(accentColor.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(TactileScaleButtonStyle())
                    
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            habitStore.incrementAmount(id: habit.id, step: habit.stepAmount * 2, on: activeDateKey)
                        }
                    } label: {
                        Text("+\(Int(habit.stepAmount * 2)) \(habit.unit)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(accentColor.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(TactileScaleButtonStyle())
                    
                    Spacer()
                }
            }
        }
        .padding(.leading, 54)
    }
    
    private var repsControlsRow: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(1...min(10, max(1, habit.targetReps)), id: \.self) { idx in
                    Circle()
                        .fill(idx <= currentReps ? accentColor : Color.secondary.opacity(0.22))
                        .frame(width: 7, height: 7)
                        .animation(.snappy(duration: 0.18), value: currentReps)
                }
            }
            
            Spacer()
            
            if !isLockedMissed {
                HStack(spacing: 6) {
                    Button {
                        withAnimation(.snappy(duration: 0.18)) {
                            habitStore.stepReps(id: habit.id, delta: -1, on: activeDateKey)
                        }
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.secondary)
                            .frame(width: 26, height: 26)
                            .background(Color.primary.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.88))
                    
                    Text("\(currentReps)/\(habit.targetReps)")
                        .font(.caption.monospacedDigit().weight(.heavy))
                        .contentTransition(.numericText())
                        .frame(minWidth: 28)
                    
                    Button {
                        withAnimation(.snappy(duration: 0.18)) {
                            habitStore.stepReps(id: habit.id, delta: 1, on: activeDateKey)
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(accentColor, in: Circle())
                    }
                    .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.88))
                }
            }
        }
        .padding(.leading, 54)
    }
    
    private var timerControlsRow: some View {
        let isThisRunning = (habitStore.activeTimerHabitId == habit.id && habitStore.isTimerRunning)
        
        return HStack(alignment: .center) {
            HStack(spacing: 5) {
                Image(systemName: "stopwatch")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("\(habit.targetDurationMinutes) min focus session")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button {
                habitStore.triggerHaptic(.light)
                onOpenTimer?()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isThisRunning ? "waveform" : "play.fill")
                        .font(.system(size: 9.5, weight: .bold))
                    Text(isThisRunning ? "Focusing..." : (isCompleted ? "Focus Again" : "Start Timer"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "#FF6A3D"), Color(hex: "#FF8C5A")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .shadow(color: Color(hex: "#FF6A3D").opacity(0.32), radius: 3, y: 1.5)
            }
            .buttonStyle(TactileScaleButtonStyle(pressedScale: 0.92))
        }
        .padding(.leading, 54)
    }
}

// MARK: - Wrapping Horizontal Flow Layout for Metadata & Tag Pills

private struct WrappingHStack: Layout {
    var horizontalSpacing: CGFloat = 5
    var verticalSpacing: CGFloat = 4
    
    private struct RowItem {
        let index: Int
        let size: CGSize
    }
    
    private struct Row {
        var items: [RowItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let maxRowWidth = rows.map(\.width).max() ?? 0
        let totalHeight = rows.reduce(0) { $0 + $1.height } + max(0, CGFloat(rows.count - 1)) * verticalSpacing
        if let proposedWidth = proposal.width, proposedWidth.isFinite {
            return CGSize(width: min(proposedWidth, maxRowWidth), height: totalHeight)
        }
        return CGSize(width: maxRowWidth, height: totalHeight)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: ProposedViewSize(width: bounds.width, height: bounds.height), subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row.items {
                let itemY = y + (row.height - item.size.height) / 2
                subviews[item.index].place(
                    at: CGPoint(x: x, y: itemY),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: item.size.width, height: item.size.height)
                )
                x += item.size.width + horizontalSpacing
            }
            y += row.height + verticalSpacing
        }
    }
    
    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        guard !subviews.isEmpty else { return [] }
        let maxWidth: CGFloat
        if let w = proposal.width, w.isFinite {
            maxWidth = max(0, w)
        } else {
            maxWidth = .infinity
        }
        
        var rows: [Row] = []
        var currentRow = Row()
        
        for index in subviews.indices {
            let subview = subviews[index]
            let subProposal = (maxWidth.isFinite && maxWidth > 0)
                ? ProposedViewSize(width: maxWidth, height: nil)
                : .unspecified
            let rawSize = subview.sizeThatFits(subProposal)
            let itemWidth = (maxWidth.isFinite && maxWidth > 0) ? min(rawSize.width, maxWidth) : rawSize.width
            let itemSize = CGSize(width: itemWidth, height: rawSize.height)
            
            let neededWidth = currentRow.items.isEmpty ? itemSize.width : (currentRow.width + horizontalSpacing + itemSize.width)
            if !currentRow.items.isEmpty && neededWidth > maxWidth {
                rows.append(currentRow)
                currentRow = Row(
                    items: [RowItem(index: index, size: itemSize)],
                    width: itemSize.width,
                    height: itemSize.height
                )
            } else {
                currentRow.items.append(RowItem(index: index, size: itemSize))
                currentRow.width = neededWidth
                currentRow.height = max(currentRow.height, itemSize.height)
            }
        }
        
        if !currentRow.items.isEmpty {
            rows.append(currentRow)
        }
        return rows
    }
}
