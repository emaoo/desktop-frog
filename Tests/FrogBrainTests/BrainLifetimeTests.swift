import Testing
import Foundation
import FrogBrain

/// A made-up owner and a checker for a whole day. The checker works only from the events the brain
/// returned and from what this file did to the brain (the inputs, clicks, drags and wakes it made),
/// never from the brain's own state.
struct DayModel {
    // What the events say the frog is doing.
    var current = Activity.sitting
    var since = 0.0
    // What this file did. The owner's last sign is the latest of their input, a hand call and a wake.
    var lastSign = 0.0
    var problems: [String] = []
    var jumps = 0, aways = 0, naps = 0, drags = 0, wakes = 0, returns = 0, laptops = 0

    mutating func problem(_ text: String, at now: Double) {
        if problems.count < 5 { problems.append("t=\(now): \(text)") }
    }

    var routine: Bool { current == .sitting || current == .laptop || current == .nap }

    /// How long the current stretch between two checks is, so how late the next check may make things.
    var checkGap = 1.0
    var tickFinishedAJump = false

    /// Reads one call's events. `call` is what this file asked for.
    mutating func observe(_ events: [BrainEvent], at now: Double, call: String) {
        for event in events {
            switch event {
            case .changed(let from, let to, let reason):
                if from != current { problem("changed from \(from) but the frog was \(current)", at: now) }
                if to == .jumping && !(call == "click" && reason == .clicked) { problem("jumped after \(call)", at: now) }
                // Nothing cuts a jump or a drag short: only the end of the jump and the drop end them.
                if from == .jumping && reason != .jumpEnded { problem("jump ended by \(reason)", at: now) }
                if from == .dragging && reason != .dropped { problem("drag ended by \(reason)", at: now) }
                if from == .jumping && (now - since < 3.2 - 1e-9 || now - since > 3.2 + checkGap) {
                    problem("jump lasted \(now - since) with checks \(checkGap) apart", at: now)
                }
                if reason == .jumpEnded && call == "tick" { tickFinishedAJump = true }
                if to == .awaySleep {
                    if now - lastSign < 300 { problem("away sleep after only \(now - lastSign) s", at: now) }
                    if reason != .ownerAway { problem("away sleep for \(reason)", at: now) }
                    aways += 1
                }
                if from == .awaySleep && to == .sitting && reason == .ownerReturned && now - lastSign >= 300 {
                    problem("returned though idle was \(now - lastSign)", at: now)
                }
                if from == .awaySleep && reason == .timeUp { problem("away sleep timed out", at: now) }
                if reason == .timeUp && (now - since < 300 || now - since > 600 + checkGap) {
                    problem("\(from) ended by time after \(now - since) with checks \(checkGap) apart", at: now)
                }
                if to == .jumping { jumps += 1 }
                if to == .nap { naps += 1 }
                if to == .laptop { laptops += 1 }
                if to == .dragging { drags += 1 }
                if reason == .macWoke { wakes += 1 }
                if reason == .ownerReturned { returns += 1 }
                current = to
                since = now
            case .blink, .croak:
                if current != .sitting && current != .laptop { problem("\(event) while \(current)", at: now) }
            }
        }
    }

    /// Checks after each check (tick). A tick that finishes a jump leaves the five-minute rule to the next one.
    mutating func checkRest(at now: Double) {
        if routine && now - since > 600 { problem("\(current) still going after \(now - since)", at: now) }
        if current == .jumping && now - since >= 3.2 { problem("still jumping after \(now - since)", at: now) }
        if !tickFinishedAJump {
            if routine && now - lastSign >= 300 { problem("\(current) with idle \(now - lastSign)", at: now) }
            if current == .awaySleep && now - lastSign < 300 { problem("away with idle \(now - lastSign)", at: now) }
        }
        tickFinishedAJump = false
    }
}

/// One simulated day. The owner alternates between working at some pace and breaks, and now and then
/// clicks, drags or closes and opens the lid. Those calls come at any moment, between checks. The checks
/// are a second apart, now and then a few seconds late and rarely minutes late.
func simulateADay(seed: UInt64, hours: Int = 24) -> DayModel {
    var rng = SeededRandom(seed: seed &+ 7_000_000)
    func chance(_ p: Double) -> Bool { Double.random(in: 0..<1, using: &rng) < p }

    var brain = Brain(now: 0, seed: seed)
    var model = DayModel()
    var lastInput = 0.0, sleepBonus = 0.0       // what the system would call idle: since input, plus hours asleep
    var breakLeft = 0, dragLeft = 0
    var pace = 0.3
    var nextCheck = 1.0

    for second in 1...(hours * 3600) {
        let end = Double(second)
        let now = end - Double.random(in: 0..<1, using: &rng)       // when the owner's input and hand calls happen
        var inputNow = false

        // The owner's own pace and breaks.
        if breakLeft > 0 { breakLeft -= 1 }
        else if chance(1.0 / 400) {
            breakLeft = chance(0.5) ? Int.random(in: 30...290, using: &rng) : Int.random(in: 300...4000, using: &rng)
            pace = [0.05, 0.3, 0.8].randomElement(using: &rng)!
        } else if chance(pace) { inputNow = true }

        func sign() { lastInput = now; sleepBonus = 0; model.lastSign = now }
        if inputNow { sign() }

        // Hands. A click or drag is itself input and ends a break.
        if dragLeft > 0 {
            sign()
            dragLeft -= 1
            if dragLeft == 0 {
                let events = brain.dropped(now: now)
                if model.current != .dragging { model.problem("test error: no drag to drop", at: now) }
                model.observe(events, at: now, call: "drop")
                if model.current != .sitting { model.problem("drop left \(model.current)", at: now) }
            }
        } else if chance(breakLeft > 0 ? 1.0 / 4000 : 1.0 / 1500) {
            sign(); breakLeft = 0
            let busy = model.current == .dragging || (model.current == .jumping && now < model.since + 3.2)
            let events = brain.clicked(now: now)
            model.observe(events, at: now, call: "click")
            let jumped = events.contains { event in
                if case .changed(_, .jumping, .clicked) = event { true } else { false }
            }
            if jumped == busy { model.problem("click \(jumped ? "jumped wrongly" : "ignored wrongly")", at: now) }
        } else if chance(breakLeft > 0 ? 1.0 / 8000 : 1.0 / 3000) {
            sign(); breakLeft = 0
            let busy = model.current == .dragging || (model.current == .jumping && now < model.since + 3.2)
            let events = brain.dragBegan(now: now)
            model.observe(events, at: now, call: "dragBegan")
            let began = events.contains { event in
                if case .changed(_, .dragging, .dragBegan) = event { true } else { false }
            }
            if began == busy { model.problem("dragBegan \(began ? "began wrongly" : "ignored wrongly")", at: now) }
            if began { dragLeft = Int.random(in: 1...40, using: &rng) }
        } else if model.current != .dragging && chance(1.0 / 8000) {
            // The lid opens. The system's idle now counts the hours asleep.
            model.lastSign = now
            sleepBonus = 30_000
            let events = brain.macWoke(now: now)
            model.observe(events, at: now, call: "wake")
            let jumpUnderWay = model.current == .jumping && now < model.since + 3.2
            if !jumpUnderWay && model.current != .sitting { model.problem("wake left \(model.current)", at: now) }
        }

        // The check, unless this one is late.
        guard end >= nextCheck else { continue }
        let events = brain.tick(now: end, secondsSinceInput: end - lastInput + sleepBonus)
        model.observe(events, at: end, call: "tick")
        model.checkRest(at: end)
        let late = chance(1.0 / 20_000) ? Double(Int.random(in: 60...300, using: &rng))
            : chance(1.0 / 300) ? Double(Int.random(in: 2...5, using: &rng)) : 1.0
        nextCheck = end + late
        model.checkGap = late
    }
    return model
}

@Suite struct BrainLifetimeTests {
    @Test(arguments: 0..<200)
    func aDayNeverGetsStuck(seed: Int) {
        let model = simulateADay(seed: UInt64(seed))
        #expect(model.problems.isEmpty, "seed \(seed): \(model.problems)")
        // The day really did use the hand, the lid and both kinds of sleep.
        #expect(model.jumps > 0 && model.aways > 0 && model.returns > 0 && model.naps > 0 && model.laptops > 0)
    }

    @Test func noBacklogAfterAGap() {
        // The lid was shut for 8 hours and the first check afterwards has everything overdue.
        for seed in 0..<UInt64(100) {
            var d = BrainDriver(seed: seed)
            d.run(ticks: 50, input: { _ in true })
            d.now += 8 * 3600
            let first = d.step(input: true)
            #expect(activityChanges(first).count <= 1, "seed \(seed)")
            #expect(first.filter { $0 == .blink }.count <= 1 && first.filter { $0 == .croak }.count <= 1)
            // Then calm: no second change, no croak (the next is 300 s away), and blinks no closer than 4 s.
            var blinks = 0
            d.run(ticks: 10, input: { _ in true }, observe: { _, _, events in
                #expect(activityChanges(events).isEmpty)
                blinks += events.filter { $0 == .blink }.count
                #expect(!events.contains(.croak))
            })
            #expect(blinks <= 3)
        }
    }

    @Test func aGapDuringAJumpGivesOneChangePerTick() {
        var b = Brain(now: 0, seed: 3)
        _ = b.tick(now: 5, secondsSinceInput: 1)
        _ = b.clicked(now: 6)
        let gap = 6.0 + 8 * 3600
        // The jump ends, and the five-minute rule waits for the next tick.
        #expect(activityChanges(b.tick(now: gap, secondsSinceInput: 8 * 3600)) == [change(.jumping, .sitting, .jumpEnded)])
        #expect(activityChanges(b.tick(now: gap + 1, secondsSinceInput: 8 * 3600 + 1)) == [change(.sitting, .awaySleep, .ownerAway)])
    }

    @Test func wakesLoseNoAwakeTime() {
        // The next croak is due after 400 awake seconds. The app's clock stops while the Mac sleeps, so
        // ten wakes along the way (each its own second) change nothing: the croak comes at 400 s.
        var t = routineOnly()
        t.croakGap = 400...400
        t.activityLength = 99_999...99_999
        t.sittingBlinkGap = 99_999...99_999
        var d = BrainDriver(seed: 1, timings: t)
        var croaks: [Double] = []
        for second in 1...500 {
            let events = second % 40 == 0
                ? d.hand(isInput: false) { $0.macWoke(now: $1) }
                : d.step(input: true)
            if events.contains(.croak) { croaks.append(d.now) }
        }
        #expect(croaks == [400])
    }
}
