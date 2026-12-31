/// Interfața e în engleză, iar lecțiile și răspunsurile în română.
/// Materiile și clasele sunt scrise în bază în română; aici primesc doar numele de pe butoane.
public enum Interfata {
    static let materii: [String: String] = [
        "Matematică": "Mathematics", "Informatică": "Computer Science", "Fizică": "Physics", "Chimie": "Chemistry", "Biologie": "Biology",
        "Istorie": "History", "Geografie": "Geography", "Limba și literatura română": "Romanian", "Limba engleză": "English", "Limba franceză": "French",
        "Logică": "Logic", "Psihologie": "Psychology", "Economie": "Economics", "Filosofie": "Philosophy", "Educație civică": "Civics",
        "Legislație": "Law texts", "Cultură generală": "General knowledge", "Fapte interesante": "Fun facts", "Medicină": "Medicine", "Drept": "Law", "Inginerie": "Engineering", "Viața de zi cu zi": "Everyday life",
        "Arte vizuale": "Visual arts", "Muzică": "Music", "Educație tehnologică": "Technology", "Limba latină": "Latin", "Dicționar": "Dictionary",
    ]
    public static func materie(_ m: String) -> String { materii[m] ?? m }

    private static let clase = ["V": 5, "VI": 6, "VII": 7, "VIII": 8, "IX": 9, "X": 10, "XI": 11, "XII": 12]
    public static func clasa(_ c: String) -> String {
        if let n = clase[c] { return "Grade \(n)" }
        return c.isEmpty ? "General" : c == "Facultate" ? "University" : c
    }
}
