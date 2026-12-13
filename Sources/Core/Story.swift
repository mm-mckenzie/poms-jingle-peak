import Foundation

/// Who is talking in a cutscene.
public enum Speaker: String { case pom = "Pom", nutmeg = "Nan Nutmeg", drift = "Old Drift", star = "The Star" }

/// Something that happens on stage as a line begins.
public enum StageCue { case driftArrives, starGoesOut, driftSulks, driftStorms, driftLeaves, present
    /// World 2: Old Drift drops by as a friend; the star turns; the tree shoots up.
    case driftVisits, starTurns, treeGrows }

public struct StoryLine {
    public let who: Speaker, text: String, cue: StageCue?
    public init(_ who: Speaker, _ text: String, _ cue: StageCue? = nil) { self.who = who; self.text = text; self.cue = cue }
}

public struct Cutscene {
    public let theme: String, music: String
    /// Set at the foot of the Great Tree, once it has grown.
    public let underTree: Bool
    public let lines: [StoryLine]
    public init(theme: String, music: String, underTree: Bool = false, lines: [StoryLine]) { self.theme = theme; self.music = music; self.underTree = underTree; self.lines = lines }
}

/// The story, told when a world's first level or a boss fight starts. Keyed by level id: to give a new world or
/// boss its own scene, add it here (a test checks that none is missing).
public enum Story {
    public static let scenes: [String: Cutscene] = [
        "w0-1": Cutscene(theme: "village", music: "map", lines: [
            .init(.nutmeg, "Pom! There you are. Tomorrow is Christmas Eve, and you've got a whole mountain of presents to deliver."),
            .init(.pom, "I know, Nan Nutmeg! I can't wait! There's just one little problem…"),
            .init(.nutmeg, "Oh dear. What is it?"),
            .init(.pom, "I was only built this morning. I don't know how to do ANYTHING."),
            .init(.nutmeg, "Ha! Then it's a good thing I run the Snowman School. Every snowman on Jingle Peak has learned from me."),
            .init(.nutmeg, "I'll be waiting along the way. Whenever you reach me, I'll show you something new, and then you can try it."),
            .init(.pom, "Running, jumping, all of it?"),
            .init(.nutmeg, "All of it, dear. Hat on, scarf tight. Class begins!"),
        ]),
        "w1-1": Cutscene(theme: "village", music: "map", lines: [
            .init(.nutmeg, "There you are, Pom! It's Christmas Eve, and every present is wrapped and ready."),
            .init(.pom, "Then I'm off, Nan Nutmeg! When the last one reaches the great tree on the summit, Christmas begins!"),
            .init(.drift, "Christmas, Christmas, CHRISTMAS! Every year, the same jolly racket!", .driftArrives),
            .init(.nutmeg, "Old Drift! The storm cloud from the top of the mountain!"),
            .init(.drift, "No star. No singing. This year, all you're getting is SNOW!", .starGoesOut),
            .init(.pom, "The treetop star! He's blown it right out!", .driftLeaves),
            .init(.nutmeg, "And his blizzard has buried every road. No sleigh will get through that."),
            .init(.pom, "Then I'll go on foot, one chimney at a time. I'm a snowman. What's a little snow?"),
            .init(.nutmeg, "Open the glowing gifts along the way. There's old magic in them, and you'll need it."),
            .init(.pom, "Nan… why is he so cross with Christmas?"),
            .init(.nutmeg, "Do you know, dear, I don't think anybody has ever asked him."),
            .init(.pom, "Then I'll ask him myself. Hold on, everyone. Christmas is on its way up!"),
        ]),
        "w1-4": Cutscene(theme: "treetop", music: "map", lines: [
            .init(.pom, "The great tree! I made it. Every chimney done, and just one present left…"),
            .init(.drift, "YOU! I blew, I froze, I buried you in snow, and you STILL came all the way up here?", .driftArrives),
            .init(.pom, "I had presents to deliver. And a question. Old Drift, why do you hate Christmas?"),
            .init(.drift, "…Every year I float over your roofs and look in at the windows.", .driftSulks),
            .init(.drift, "Everybody is laughing. Everybody has a present with their name on it. Everybody but me."),
            .init(.pom, "Nobody has ever given you one? Not even once?"),
            .init(.drift, "I DON'T WANT TO TALK ABOUT IT! If I can't have Christmas, then NOBODY can!", .driftStorms),
            .init(.pom, "He's too upset to listen. I'll have to calm that storm down first."),
            .init(.pom, "And then… I know exactly who this last present is for.", .present),
        ]),
        "w2-1": Cutscene(theme: "village", music: "map", underTree: true, lines: [
            .init(.nutmeg, "My word. It goes right up through the clouds!"),
            .init(.pom, "It's bigger than the whole mountain. Which way do I go, Nan?"),
            .init(.nutmeg, "Up, dear. Always up. There's a great big bulb at the end of every stage. Light it, and that part of the tree wakes up again."),
            .init(.drift, "Wait, wait! One more thing! If you find any Sticky Mittens, put them on. You can cling to walls with those!", .driftVisits),
            .init(.pom, "How do you know there are mittens up there?"),
            .init(.drift, "…I may have blown a whole box of them into the branches last winter. Sorry."),
            .init(.pom, "Ha! Then I'll put them to good use. Here I go!"),
        ]),
        "w2-7": Cutscene(theme: "crooked", music: "map", lines: [
            .init(.pom, "The top of the tree! Hello? Star? It's me, Pom. I've come to help."),
            .init(.star, "Go away. Don't look at me. I'm all crooked."),
            .init(.pom, "You're hurt. There's a crack right through you."),
            .init(.star, "It's dark in here. I was meant to be the brightest thing on the mountain, and now I make everything GLOOMY!"),
            .init(.pom, "All those bulbs up here have gone out. No wonder it feels dark."),
            .init(.star, "Stay back! The gloom just comes pouring out of me, and I can't stop it!", .driftStorms),
            .init(.pom, "Then I won't fight you. I'll light every bulb on these branches, until you remember how to shine."),
        ]),
    ]

    /// The way to a new world, shown once, when the boss before it has been beaten. Keyed by world id.
    public static let arrivals: [String: Cutscene] = [
        "w2": Cutscene(theme: "village", music: "map", lines: [
            .init(.nutmeg, "What a Christmas, Pom! And just look at that star. It's shining brighter than ever."),
            .init(.drift, "Pom! Nan! Come quick! It's the star! I didn't do it this time, I PROMISE!", .driftVisits),
            .init(.pom, "Old Drift? Slow down. What's the matter?"),
            .init(.drift, "When I blew it out, I must have cracked it. And now something dark has crept in through the crack…", .starTurns),
            .init(.nutmeg, "Gloom. Oh, that poor star. It's all crooked."),
            .init(.pom, "Nan, the tree! It's GROWING!", .treeGrows),
            .init(.drift, "I tried to fly up and help, but that light blows clouds away like dandelion fluff."),
            .init(.nutmeg, "Then somebody will have to climb it. Branch by branch, from the very bottom to the very top."),
            .init(.pom, "I'm good at climbing! And I've got a spare scarf."),
            .init(.drift, "You'd do that? For something I broke?"),
            .init(.pom, "That's what friends are for. Keep the cocoa warm!"),
        ]),
    ]
}

/// Types the lines out one at a time and waits for the player after each.
public struct StoryPlayer {
    public static let lettersPerSecond = 42.0
    public let story: Cutscene
    public private(set) var index = 0
    public private(set) var done = false
    private var typed = 0.0
    public init(_ story: Cutscene) { self.story = story; done = story.lines.isEmpty }
    public var line: StoryLine { story.lines[index] }
    /// Letters of the current line on show.
    public var shown: Int { min(line.text.count, Int(typed)) }
    public var lineFinished: Bool { shown == line.text.count }
    public mutating func tick(_ dt: Double) { typed += dt * StoryPlayer.lettersPerSecond }
    /// Finishes the line being typed, or moves on from a finished one.
    public mutating func confirm() {
        guard !done else { return }
        if !lineFinished { typed = Double(line.text.count) }
        else if index + 1 < story.lines.count { index += 1; typed = 0 }
        else { done = true }
    }
    public mutating func skip() { done = true }
}
