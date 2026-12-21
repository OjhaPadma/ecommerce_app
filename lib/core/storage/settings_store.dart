import 'package:ecommerce_app/core/storage/hive_boxes.dart';
import 'package:hive/hive.dart';

class SettingsStore {
  SettingsStore({Box<dynamic>? box})
    : _box = box ?? Hive.box<dynamic>(HiveBoxes.settings);

  final Box<dynamic> _box;

  bool get onboarded => _box.get('onboarded') == true;

  Future<void> completeOnboarding() => _box.put('onboarded', true);
}
