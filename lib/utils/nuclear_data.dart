class NuclearCountry {
  final String name;
  final String flag;
  final int warheads;
  final String description;

  const NuclearCountry({
    required this.name,
    required this.flag,
    required this.warheads,
    required this.description,
  });
}

const List<NuclearCountry> nuclearArsenalData = [
  NuclearCountry(
    name: "Russia",
    flag: "🇷🇺",
    warheads: 5580,
    description: "World's largest reported nuclear stockpile.",
  ),
  NuclearCountry(
    name: "USA",
    flag: "🇺🇸",
    warheads: 5044,
    description: "Leading nuclear triad capabilities.",
  ),
  NuclearCountry(
    name: "China",
    flag: "🇨🇳",
    warheads: 500,
    description: "Rapidly expanding strategic arsenal.",
  ),
  NuclearCountry(
    name: "France",
    flag: "🇫🇷",
    warheads: 290,
    description: "Submarine-based deterrent focus.",
  ),
  NuclearCountry(
    name: "United Kingdom",
    flag: "🇬🇧",
    warheads: 225,
    description: "Single-platform (Trident) deterrence.",
  ),
  NuclearCountry(
    name: "Pakistan",
    flag: "🇵🇰",
    warheads: 170,
    description: "Diverse land-based delivery systems.",
  ),
  NuclearCountry(
    name: "India",
    flag: "🇮🇳",
    warheads: 170,
    description: "Developing robust triad capabilities.",
  ),
  NuclearCountry(
    name: "Israel",
    flag: "🇮🇱",
    warheads: 90,
    description: "Undeclared but universally recognized.",
  ),
  NuclearCountry(
    name: "North Korea",
    flag: "🇰🇵",
    warheads: 50,
    description: "Active nuclear and missile testing.",
  ),
];
