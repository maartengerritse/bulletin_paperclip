import Foundation
import AVFoundation

class VoiceService: ObservableObject {  
    @Published var availableVoices: [VoiceOption] = []
    @Published var host1Voice: VoiceOption?
    @Published var host2Voice: VoiceOption?
    @Published var isGeneratingAudio = false
    @Published var audioURL: URL?

    private let audioPlayer = AVPlayer()

    init() {
        setupAvailableVoices()
        loadSavedVoices()
    }

    // MARK: - Available Voices
    private func setupAvailableVoices() {
        availableVoices = [
            VoiceOption(id: "voice_1", name: "James", gender: .male, age: .middle, accent: .british),
            VoiceOption(id: "voice_2", name: "Emma", gender: .female, age: .young, accent: .british),
            VoiceOption(id: "voice_3", name: "Oliver", gender: .male, age: .mature, accent: .british),
            VoiceOption(id: "voice_4", name: "Sophia", gender: .female, age: .middle, accent: .us),
            VoiceOption(id: "voice_5", name: "Michael", gender: .male, age: .young, accent: .us),
            VoiceOption(id: "voice_6", name: "Charlotte", gender: .female, age: .mature, accent: .british),
            VoiceOption(id: "voice_7", name: "Daniel", gender: .male, age: .middle, accent: .us),
            VoiceOption(id: "voice_8", name: "Isabella", gender: .female, age: .young, accent: .us)
        ]

        // Set defaults if not already set
        if host1Voice == nil {
            host1Voice = availableVoices[0] // James - British male
        }
        if host2Voice == nil {
            host2Voice = availableVoices[1] // Emma - British female
        }
    }

    // MARK: - Voice Selection
    func selectVoiceForHost1(_ voice: VoiceOption) {
        host1Voice = voice
        saveVoices()
    }

    func selectVoiceForHost2(_ voice: VoiceOption) {
        host2Voice = voice
        saveVoices()
    }

    // MARK: - Generate Audio
    func generateBulletinAudio(from bulletinData: BulletinData) async {
        await MainActor.run {
            isGeneratingAudio = true
        }

        // Generate script for the bulletin
        let script = generateScript(from: bulletinData)

        // TODO: Integrate with OpenAI or ElevenLabs TTS
        // For now, simulate audio generation
        try? await Task.sleep(nanoseconds: 2_000_000_000)

        await MainActor.run {
            isGeneratingAudio = false
            // audioURL will be set once we integrate real TTS
        }
    }

    // MARK: - Generate Script
    private func generateScript(from data: BulletinData) -> String {
        var script = ""

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .full
        let dateString = dateFormatter.string(from: data.date)

        // Opening
        script += "[Host 1] Good morning! Welcome to your daily bulletin for \(dateString).\n"

        // Weather (only if available)
        if let weather = data.weather {
            script += "[Host 2] Let's start with your weather forecast.\n\n"
            script += "[Host 1] Today in \(weather.location), we're looking at \(weather.condition.lowercased()) skies with a current temperature of \(Int(weather.temperature)) degrees. "
            script += "The high today will reach \(Int(weather.high)) degrees, with a low of \(Int(weather.low)).\n\n"
        }

        // Calendar Events
        if !data.calendarEvents.isEmpty {
            script += "[Host 2] Now for your schedule today. You have \(data.calendarEvents.count) event\(data.calendarEvents.count == 1 ? "" : "s") on your calendar.\n"

            let timeFormatter = DateFormatter()
            timeFormatter.timeStyle = .short

            for event in data.calendarEvents {
                let time = timeFormatter.string(from: event.startTime)
                script += "[Host 1] At \(time), you have \"\(event.title)\""
                if let location = event.location {
                    script += " at \(location)"
                }
                script += ".\n"
            }
            script += "\n"
        }

        // Emails
        if !data.emailSummaries.isEmpty {
            let importantCount = data.emailSummaries.filter { $0.isImportant }.count
            script += "[Host 2] Moving on to your emails. You have \(data.emailSummaries.count) new message\(data.emailSummaries.count == 1 ? "" : "s")"
            if importantCount > 0 {
                script += ", including \(importantCount) marked as important"
            }
            script += ".\n"

            for email in data.emailSummaries.prefix(3) {
                script += "[Host 1] From \(email.from): \"\(email.subject)\".\n"
            }
            script += "\n"
        }

        // News
        if !data.newsArticles.isEmpty {
            script += "[Host 2] And now for today's headlines.\n"
            for (index, article) in data.newsArticles.enumerated() {
                let host = index % 2 == 0 ? "[Host 1]" : "[Host 2]"
                script += "\(host) \(article.title). \(article.summary)\n"
            }
            script += "\n"
        }

        // Closing
        script += "[Host 1] That's all for your morning bulletin.\n"
        script += "[Host 2] Have a wonderful day!\n"

        return script
    }

    // MARK: - Persistence
    private func saveVoices() {
        if let host1 = host1Voice, let encoded1 = try? JSONEncoder().encode(host1) {
            UserDefaults.standard.set(encoded1, forKey: "host1Voice")
        }
        if let host2 = host2Voice, let encoded2 = try? JSONEncoder().encode(host2) {
            UserDefaults.standard.set(encoded2, forKey: "host2Voice")
        }
    }

    private func loadSavedVoices() {
        if let data1 = UserDefaults.standard.data(forKey: "host1Voice"),
           let voice1 = try? JSONDecoder().decode(VoiceOption.self, from: data1) {
            host1Voice = voice1
        }
        if let data2 = UserDefaults.standard.data(forKey: "host2Voice"),
           let voice2 = try? JSONDecoder().decode(VoiceOption.self, from: data2) {
            host2Voice = voice2
        }
    }
}
