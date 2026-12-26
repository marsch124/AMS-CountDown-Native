import Foundation

// The symbols a countdown can have (Apple's SF Symbols), with the words the search finds them by.
// `web` is the name the same picture had in the web CountDown, so a countdown brought in keeps its picture.

public enum Symbols {
    public struct Entry: Sendable, Equatable, Identifiable {
        public let symbol: String
        public let label: String
        public let words: String
        public let web: [String]
        public var id: String { symbol }
        init(_ symbol: String, _ label: String, _ words: String, web: [String] = []) {
            self.symbol = symbol; self.label = label; self.words = words; self.web = web
        }
    }

    public static let all: [Entry] = [
        Entry("sunset.fill", "Sunset", "retirement sun evening horizon rest pension", web: ["sunset"]),
        Entry("sunrise.fill", "Sunrise", "morning sun new start day begin", web: ["sunrise"]),
        Entry("hourglass", "Hourglass", "time countdown wait sand", web: ["hourglass"]),
        Entry("clock.fill", "Clock", "time hour watch minute", web: ["clock"]),
        Entry("alarm.fill", "Alarm", "clock morning wake ring early", web: ["alarm"]),
        Entry("calendar", "Calendar", "date day month plan appointment", web: ["calendar"]),
        Entry("star.fill", "Star", "favourite wish night special", web: ["star"]),
        Entry("sparkles", "Sparkle", "magic shine special glitter", web: ["sparkle"]),
        Entry("heart.fill", "Heart", "love valentine anniversary romance", web: ["heart"]),
        Entry("diamond.fill", "Ring", "wedding engagement marriage diamond", web: ["ring"]),
        Entry("birthday.cake.fill", "Cake", "birthday party celebration candle", web: ["cake"]),
        Entry("gift.fill", "Gift", "present birthday christmas surprise", web: ["gift"]),
        Entry("balloon.fill", "Balloon", "party birthday celebration confetti fest fun", web: ["balloon", "party"]),
        Entry("fireworks", "Fireworks", "new year celebration night"),
        Entry("wineglass.fill", "Glass", "toast cheers wine champagne dinner", web: ["champagne", "wine", "cocktail"]),
        Entry("trophy.fill", "Trophy", "win prize award victory cup", web: ["trophy"]),
        Entry("medal.fill", "Medal", "award win sport race", web: ["medal"]),
        Entry("flag.fill", "Flag", "goal finish milestone target", web: ["flag"]),
        Entry("paperplane.fill", "Take-off", "launch start go rocket", web: ["rocket"]),
        Entry("graduationcap.fill", "Graduation", "school university exam study degree", web: ["graduation"]),
        Entry("stroller.fill", "Baby", "child birth family newborn", web: ["baby"]),
        Entry("house.fill", "House", "home move new build flat", web: ["house"]),
        Entry("key.fill", "Key", "home move new house unlock", web: ["key"]),
        Entry("briefcase.fill", "Briefcase", "work job office career", web: ["briefcase"]),
        Entry("laptopcomputer", "Laptop", "computer work project mac", web: ["laptop"]),
        Entry("iphone", "Phone", "call mobile iphone", web: ["phone"]),
        Entry("envelope.fill", "Mail", "letter message post", web: ["envelope"]),
        Entry("bell.fill", "Bell", "reminder ring", web: ["bell"]),
        Entry("lightbulb.fill", "Idea", "light bulb inspiration", web: ["lightbulb"]),
        Entry("hammer.fill", "Hammer", "tool build renovation repair", web: ["hammer"]),
        Entry("pencil", "Pencil", "write draw note sign", web: ["pencil"]),
        Entry("book.fill", "Book", "read study learn", web: ["book"]),
        Entry("chart.line.uptrend.xyaxis", "Chart", "growth progress money up", web: ["chart"]),
        Entry("banknote.fill", "Money", "cash pay finance", web: ["coin"]),
        Entry("airplane", "Plane", "travel flight trip holiday fly", web: ["plane"]),
        Entry("suitcase.fill", "Suitcase", "travel trip luggage holiday pack", web: ["suitcase"]),
        Entry("beach.umbrella.fill", "Beach", "parasol holiday summer sea sand", web: ["beach", "palm"]),
        Entry("sun.max.fill", "Sun", "summer warm weather", web: ["sun"]),
        Entry("mountain.2.fill", "Mountain", "hike climb outdoor summit", web: ["mountain"]),
        Entry("tent.fill", "Tent", "camping outdoor nature", web: ["tent"]),
        Entry("flame.fill", "Campfire", "fire camping outdoor", web: ["campfire"]),
        Entry("bus.fill", "Camper", "van motorhome caravan road", web: ["camper"]),
        Entry("car.fill", "Car", "drive road trip", web: ["car"]),
        Entry("tram.fill", "Train", "rail travel", web: ["train"]),
        Entry("sailboat.fill", "Sailboat", "boat sail sea", web: ["sailboat"]),
        Entry("ferry.fill", "Ferry", "boat ship cruise harbour", web: ["anchor"]),
        Entry("globe.europe.africa.fill", "Globe", "world travel earth", web: ["globe"]),
        Entry("map.fill", "Map", "route travel plan", web: ["map"]),
        Entry("safari.fill", "Compass", "direction travel explore", web: ["compass"]),
        Entry("ticket.fill", "Ticket", "concert show event", web: ["ticket"]),
        Entry("snowflake", "Snowflake", "winter cold snow christmas", web: ["snowflake"]),
        Entry("leaf.fill", "Leaf", "autumn nature garden", web: ["leaf"]),
        Entry("tree.fill", "Tree", "nature forest garden christmas", web: ["tree"]),
        Entry("camera.macro", "Flower", "spring garden bloom", web: ["flower"]),
        Entry("cloud.fill", "Cloud", "weather sky", web: ["cloud"]),
        Entry("cloud.rain.fill", "Rain", "weather wet", web: ["rain"]),
        Entry("moon.fill", "Moon", "night sleep", web: ["moon"]),
        Entry("water.waves", "Waves", "sea water swim", web: ["wave"]),
        Entry("rainbow", "Rainbow", "colour sky hope", web: ["rainbow"]),
        Entry("figure.run", "Running", "run race marathon sport", web: ["run"]),
        Entry("figure.pool.swim", "Swimming", "swim pool sport", web: ["swim"]),
        Entry("figure.outdoor.cycle", "Cycling", "bike ride sport", web: ["bike"]),
        Entry("figure.skiing.downhill", "Skiing", "ski winter snow sport", web: ["ski"]),
        Entry("figure.golf", "Golf", "golf round course sport", web: ["golf"]),
        Entry("figure.hiking", "Hiking", "walk hike trail"),
        Entry("tennis.racket", "Tennis", "racket match sport", web: ["tennis"]),
        Entry("soccerball", "Football", "soccer match sport", web: ["football"]),
        Entry("dumbbell.fill", "Gym", "training strength sport", web: ["dumbbell"]),
        Entry("target", "Target", "goal aim", web: ["target"]),
        Entry("wind", "Wind", "kite air", web: ["kite"]),
        Entry("cup.and.saucer.fill", "Coffee", "cafe break", web: ["coffee"]),
        Entry("mug.fill", "Mug", "beer drink", web: ["beer"]),
        Entry("fork.knife", "Dinner", "food restaurant eat pizza", web: ["cutlery", "pizza"]),
        Entry("popcorn.fill", "Treat", "ice cream snack sweet", web: ["icecream"]),
        Entry("carrot.fill", "Food", "apple healthy eat", web: ["apple"]),
        Entry("dog.fill", "Dog", "pet animal", web: ["dog"]),
        Entry("cat.fill", "Cat", "pet animal", web: ["cat"]),
        Entry("fish.fill", "Fish", "animal sea dive", web: ["fish"]),
        Entry("bird.fill", "Bird", "animal fly", web: ["bird"]),
        Entry("ladybug.fill", "Bug", "butterfly insect garden", web: ["butterfly"]),
        Entry("pawprint.fill", "Paw", "pet animal", web: ["paw"]),
        Entry("mouth.fill", "Dentist", "tooth teeth", web: ["tooth"]),
        Entry("pills.fill", "Medicine", "pill health doctor", web: ["pill"]),
        Entry("stethoscope", "Doctor", "health check hospital"),
        Entry("eyeglasses", "Glasses", "eyes optician", web: ["glasses"]),
        Entry("camera.fill", "Camera", "photo picture", web: ["camera"]),
        Entry("film.fill", "Movie", "cinema film", web: ["film"]),
        Entry("music.note", "Music", "concert song", web: ["music"]),
        Entry("headphones", "Headphones", "music listen", web: ["headphones"]),
        Entry("tv.fill", "TV", "series show", web: ["tv"]),
        Entry("gamecontroller.fill", "Games", "play game", web: ["gamepad"]),
        Entry("dice.fill", "Dice", "game luck", web: ["dice"]),
        Entry("paintpalette.fill", "Art", "paint colour", web: ["palette"]),
        Entry("umbrella.fill", "Umbrella", "rain insurance", web: ["umbrella"]),
        Entry("person.2.fill", "People", "family friends visit"),
        Entry("shippingbox.fill", "Parcel", "delivery order box"),
        Entry("bed.double.fill", "Bed", "sleep hotel rest"),
        Entry("crown.fill", "Crown", "special king queen"),
    ]

    private static let byWeb: [String: String] = {
        var out: [String: String] = [:]
        for e in all { for w in e.web { out[w] = e.symbol } }
        return out
    }()
    /// The symbol for a web icon; an hourglass when the name is unknown or empty.
    public static func forWebIcon(_ name: String) -> String { byWeb[name] ?? "hourglass" }

    /// The symbols a search finds: every word typed must be in the label or the words.
    public static func search(_ text: String) -> [Entry] {
        let words = text.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return all }
        return all.filter { e in
            let hay = (e.label + " " + e.words).lowercased()
            return words.allSatisfy { hay.contains($0) }
        }
    }
}
