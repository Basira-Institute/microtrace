import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompanionPet {
  final String id;
  final String displayName;
  final String subtitle;

  const CompanionPet({
    required this.id,
    required this.displayName,
    required this.subtitle,
  });

  String get assetPath => 'assets/pets/$id.webp';
}

const String kDefaultCompanionPetId = 'aiko';

const List<CompanionPet> kCompanionPets = [
  CompanionPet(id: 'aiko', displayName: 'Aiko', subtitle: 'Lab Scientist'),
  CompanionPet(id: 'anya', displayName: 'Anya', subtitle: 'Telepath'),
  CompanionPet(id: 'ayaka', displayName: 'Ayaka', subtitle: 'Frostblade'),
  CompanionPet(id: 'baobao', displayName: 'Baobao', subtitle: 'Panda Pal'),
  CompanionPet(id: 'chen', displayName: 'Chen', subtitle: 'Guard'),
  CompanionPet(id: 'conan', displayName: 'Conan', subtitle: 'Detective'),
  CompanionPet(id: 'furina', displayName: 'Furina', subtitle: 'Hydro Star'),
  CompanionPet(id: 'ganyu', displayName: 'Ganyu', subtitle: 'Adeptus'),
  CompanionPet(id: 'hu-tao', displayName: 'Hu Tao', subtitle: 'Director'),
  CompanionPet(id: 'kid', displayName: 'Kaito Kid', subtitle: 'Phantom'),
  CompanionPet(id: 'klee', displayName: 'Klee', subtitle: 'Spark Knight'),
  CompanionPet(id: 'lappland', displayName: 'Lappland', subtitle: 'Lupus'),
  CompanionPet(
    id: 'march-7th',
    displayName: 'March 7th',
    subtitle: 'Trailblazer',
  ),
  CompanionPet(
    id: 'new-covenant-exusiai',
    displayName: 'Exusiai',
    subtitle: 'Penguin Logi',
  ),
  CompanionPet(id: 'phoebe', displayName: 'Phoebe', subtitle: 'Acolyte'),
  CompanionPet(id: 'raiden', displayName: 'Raiden', subtitle: 'Shogun'),
  CompanionPet(
    id: 'regulus-star-antimony',
    displayName: 'Regulus',
    subtitle: 'Rock Captain',
  ),
  CompanionPet(id: 'shinchan', displayName: 'Shinchan', subtitle: 'Mischief'),
  CompanionPet(id: 'sonetto', displayName: 'Sonetto', subtitle: 'Arcanist'),
  CompanionPet(id: 'vertin', displayName: 'Vertin', subtitle: 'Timekeeper'),
  CompanionPet(id: 'yoimiya', displayName: 'Yoimiya', subtitle: 'Fireworks'),
  CompanionPet(id: 'zani', displayName: 'Zani', subtitle: 'Nightwatch'),
];

CompanionPet findCompanionPet(String? id) {
  if (id != null) {
    for (final pet in kCompanionPets) {
      if (pet.id == id) return pet;
    }
  }
  return kCompanionPets.first;
}

final companionPetProvider =
    NotifierProvider<CompanionPetNotifier, CompanionPet>(
      CompanionPetNotifier.new,
    );

class CompanionPetNotifier extends Notifier<CompanionPet> {
  static const _prefKey = 'microtrace_companion_pet_id';

  @override
  CompanionPet build() {
    _loadFromPrefs();
    return kCompanionPets.first; // Default: Aiko
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString(_prefKey);
      if (savedId != null) {
        state = findCompanionPet(savedId);
      }
    } catch (_) {
      // keep default Aiko
    }
  }

  Future<void> selectPet(CompanionPet pet) async {
    state = pet;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, pet.id);
    } catch (_) {}
  }
}
