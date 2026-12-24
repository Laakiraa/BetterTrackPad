import Foundation

/// Français si c'est la langue choisie pour l'app dans macOS, anglais pour toutes les autres.
let isFrench = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") ?? false

/// Texte d'interface dans la langue de l'app. Les deux versions côte à côte : aucune ne peut être oubliée.
func L(_ fr: String, _ en: String) -> String { isFrench ? fr : en }
