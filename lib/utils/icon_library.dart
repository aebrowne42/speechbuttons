import 'package:material_ui/material_ui.dart';

/// Categories shown as tabs in the icon picker.
enum IconCategory {
  common('Common'),
  food('Food'),
  activities('Activities'),
  emotions('Emotions');

  const IconCategory(this.label);
  final String label;
}

/// A built-in picture a button can use instead of a photo.
@immutable
class IconEntry {
  const IconEntry({
    required this.name,
    required this.icon,
    required this.category,
    required this.description,
    this.photo,
  });

  /// Stable identifier, stored in the database as `icon:<name>`.
  /// Also the default text a button with this icon speaks.
  final String name;
  final IconData icon;
  final IconCategory category;
  final String description;

  /// Optional bundled photo (an asset path) shown instead of [icon], so
  /// concrete things like foods look like the real thing. Every photo needs
  /// an entry in `PhotoCredits`.
  final String? photo;

  @override
  bool operator ==(Object other) =>
      other is IconEntry && other.name == name && other.category == category;

  @override
  int get hashCode => Object.hash(name, category);

  @override
  String toString() => 'IconEntry(name: $name, category: ${category.name})';
}

/// The built-in icon set, recovered from the original app.
abstract final class IconLibrary {
  static const List<IconEntry> icons = [
    IconEntry(name: "Hello", icon: Icons.waving_hand, category: IconCategory.common, description: "Greeting"),
    IconEntry(name: "Goodbye", icon: Icons.exit_to_app, category: IconCategory.common, description: "Farewell"),
    IconEntry(name: "Yes", icon: Icons.check_circle, category: IconCategory.common, description: "Affirmative"),
    IconEntry(name: "No", icon: Icons.cancel, category: IconCategory.common, description: "Negative"),
    IconEntry(name: "Help", icon: Icons.help, category: IconCategory.common, description: "Request assistance"),
    IconEntry(name: "Please", icon: Icons.pan_tool, category: IconCategory.common, description: "Polite request"),
    IconEntry(name: "Thank You", icon: Icons.favorite, category: IconCategory.common, description: "Gratitude"),
    IconEntry(name: "More", icon: Icons.add_circle, category: IconCategory.common, description: "Request more"),
    IconEntry(name: "Stop", icon: Icons.stop_circle, category: IconCategory.common, description: "Cease activity"),
    IconEntry(name: "Wait", icon: Icons.schedule, category: IconCategory.common, description: "Pause or wait"),
    IconEntry(name: "Go", icon: Icons.play_arrow, category: IconCategory.common, description: "Start or proceed"),
    IconEntry(name: "I Love You", icon: Icons.favorite_border, category: IconCategory.common, description: "Affection"),
    IconEntry(name: "Sorry", icon: Icons.mood_bad, category: IconCategory.common, description: "Apology"),
    IconEntry(name: "Excuse Me", icon: Icons.record_voice_over, category: IconCategory.common, description: "Get attention"),
    IconEntry(name: "Good Morning", icon: Icons.wb_sunny, category: IconCategory.common, description: "Morning greeting"),
    IconEntry(name: "Good Night", icon: Icons.nightlight, category: IconCategory.common, description: "Evening greeting"),
    IconEntry(name: "All Done", icon: Icons.done_all, category: IconCategory.common, description: "Finished"),
    IconEntry(name: "Look", icon: Icons.visibility, category: IconCategory.common, description: "Direct attention"),
    IconEntry(name: "Listen", icon: Icons.hearing, category: IconCategory.common, description: "Pay attention"),
    IconEntry(name: "Hungry", icon: Icons.restaurant, category: IconCategory.food, description: "Need food"),
    IconEntry(name: "Thirsty", icon: Icons.local_drink, category: IconCategory.food, description: "Need drink"),
    IconEntry(name: "Eat", icon: Icons.restaurant_menu, category: IconCategory.food, description: "Eating action"),
    IconEntry(name: "Drink", icon: Icons.local_cafe, category: IconCategory.food, description: "Drinking action"),
    IconEntry(name: "Water", icon: Icons.water_drop, category: IconCategory.food, description: "Water", photo: "assets/food/water.jpg"),
    IconEntry(name: "Milk", icon: Icons.local_drink, category: IconCategory.food, description: "Milk", photo: "assets/food/milk.jpg"),
    IconEntry(name: "Juice", icon: Icons.emoji_food_beverage, category: IconCategory.food, description: "Juice", photo: "assets/food/juice.jpg"),
    IconEntry(name: "Apple", icon: Icons.apple, category: IconCategory.food, description: "Apple fruit", photo: "assets/food/apple.jpg"),
    IconEntry(name: "Banana", icon: Icons.nature, category: IconCategory.food, description: "Banana fruit", photo: "assets/food/banana.jpg"),
    IconEntry(name: "Bread", icon: Icons.bakery_dining, category: IconCategory.food, description: "Bread", photo: "assets/food/bread.jpg"),
    IconEntry(name: "Snack", icon: Icons.fastfood, category: IconCategory.food, description: "Snack food", photo: "assets/food/snack.jpg"),
    IconEntry(name: "Cookie", icon: Icons.cookie, category: IconCategory.food, description: "Cookie", photo: "assets/food/cookie.jpg"),
    IconEntry(name: "Ice Cream", icon: Icons.icecream, category: IconCategory.food, description: "Ice cream", photo: "assets/food/ice_cream.jpg"),
    IconEntry(name: "Pizza", icon: Icons.local_pizza, category: IconCategory.food, description: "Pizza", photo: "assets/food/pizza.jpg"),
    IconEntry(name: "Breakfast", icon: Icons.free_breakfast, category: IconCategory.food, description: "Breakfast meal", photo: "assets/food/breakfast.jpg"),
    IconEntry(name: "Lunch", icon: Icons.lunch_dining, category: IconCategory.food, description: "Lunch meal", photo: "assets/food/lunch.jpg"),
    IconEntry(name: "Dinner", icon: Icons.dinner_dining, category: IconCategory.food, description: "Dinner meal", photo: "assets/food/dinner.jpg"),
    IconEntry(name: "Hot", icon: Icons.local_fire_department, category: IconCategory.food, description: "Hot food/drink"),
    IconEntry(name: "Cold", icon: Icons.ac_unit, category: IconCategory.food, description: "Cold food/drink"),
    IconEntry(name: "More Food", icon: Icons.add_box, category: IconCategory.food, description: "Additional food"),
    IconEntry(name: "Play", icon: Icons.sports_esports, category: IconCategory.activities, description: "Play activity"),
    IconEntry(name: "Sleep", icon: Icons.bedtime, category: IconCategory.activities, description: "Sleep/rest"),
    IconEntry(name: "Toilet", icon: Icons.wc, category: IconCategory.activities, description: "Bathroom need"),
    IconEntry(name: "Bath", icon: Icons.bathtub, category: IconCategory.activities, description: "Bath/shower"),
    IconEntry(name: "Walk", icon: Icons.directions_walk, category: IconCategory.activities, description: "Walking"),
    IconEntry(name: "Run", icon: Icons.directions_run, category: IconCategory.activities, description: "Running"),
    IconEntry(name: "Read", icon: Icons.menu_book, category: IconCategory.activities, description: "Reading"),
    IconEntry(name: "Music", icon: Icons.music_note, category: IconCategory.activities, description: "Listen to music"),
    IconEntry(name: "TV", icon: Icons.tv, category: IconCategory.activities, description: "Watch TV"),
    IconEntry(name: "Video", icon: Icons.videocam, category: IconCategory.activities, description: "Watch video"),
    IconEntry(name: "Outside", icon: Icons.park, category: IconCategory.activities, description: "Go outside"),
    IconEntry(name: "Inside", icon: Icons.home, category: IconCategory.activities, description: "Go inside"),
    IconEntry(name: "School", icon: Icons.school, category: IconCategory.activities, description: "School"),
    IconEntry(name: "Work", icon: Icons.work, category: IconCategory.activities, description: "Work activity"),
    IconEntry(name: "Clean", icon: Icons.cleaning_services, category: IconCategory.activities, description: "Cleaning"),
    IconEntry(name: "Dress", icon: Icons.checkroom, category: IconCategory.activities, description: "Get dressed"),
    IconEntry(name: "Exercise", icon: Icons.fitness_center, category: IconCategory.activities, description: "Physical exercise"),
    IconEntry(name: "Draw", icon: Icons.draw, category: IconCategory.activities, description: "Drawing/art"),
    IconEntry(name: "Sing", icon: Icons.mic, category: IconCategory.activities, description: "Singing"),
    IconEntry(name: "Dance", icon: Icons.nightlife, category: IconCategory.activities, description: "Dancing"),
    IconEntry(name: "Happy", icon: Icons.sentiment_very_satisfied, category: IconCategory.emotions, description: "Feeling happy"),
    IconEntry(name: "Sad", icon: Icons.sentiment_very_dissatisfied, category: IconCategory.emotions, description: "Feeling sad"),
    IconEntry(name: "Scared", icon: Icons.sentiment_neutral, category: IconCategory.emotions, description: "Feeling scared"),
    IconEntry(name: "Angry", icon: Icons.mood_bad, category: IconCategory.emotions, description: "Feeling angry"),
    IconEntry(name: "Tired", icon: Icons.airline_seat_individual_suite, category: IconCategory.emotions, description: "Feeling tired"),
    IconEntry(name: "Sick", icon: Icons.sick, category: IconCategory.emotions, description: "Feeling sick"),
    IconEntry(name: "Hurt", icon: Icons.healing, category: IconCategory.emotions, description: "Feeling pain"),
    IconEntry(name: "Excited", icon: Icons.celebration, category: IconCategory.emotions, description: "Feeling excited"),
    IconEntry(name: "Calm", icon: Icons.self_improvement, category: IconCategory.emotions, description: "Feeling calm"),
    IconEntry(name: "Worried", icon: Icons.psychology_alt, category: IconCategory.emotions, description: "Feeling worried"),
    IconEntry(name: "Confused", icon: Icons.help_outline, category: IconCategory.emotions, description: "Feeling confused"),
    IconEntry(name: "Bored", icon: Icons.sentiment_dissatisfied, category: IconCategory.emotions, description: "Feeling bored"),
    IconEntry(name: "Proud", icon: Icons.emoji_events, category: IconCategory.emotions, description: "Feeling proud"),
    IconEntry(name: "Silly", icon: Icons.sentiment_satisfied_alt, category: IconCategory.emotions, description: "Feeling silly"),
    IconEntry(name: "Love", icon: Icons.favorite, category: IconCategory.emotions, description: "Feeling love"),
    IconEntry(name: "Surprised", icon: Icons.star, category: IconCategory.emotions, description: "Feeling surprised"),
    IconEntry(name: "Nervous", icon: Icons.battery_alert, category: IconCategory.emotions, description: "Feeling nervous"),
    IconEntry(name: "Lonely", icon: Icons.person_outline, category: IconCategory.emotions, description: "Feeling lonely"),
    IconEntry(name: "Peaceful", icon: Icons.spa, category: IconCategory.emotions, description: "Feeling peaceful"),
    IconEntry(name: "Frustrated", icon: Icons.error_outline, category: IconCategory.emotions, description: "Feeling frustrated"),
  ];

  static List<IconEntry> getAllIcons() => icons;

  static List<IconEntry> getIconsByCategory(IconCategory category) =>
      icons.where((e) => e.category == category).toList();

  static IconEntry? getIconByName(String name) {
    for (final e in icons) {
      if (e.name == name) return e;
    }
    return null;
  }

  static int getIconCountByCategory(IconCategory category) =>
      icons.where((e) => e.category == category).length;

  /// Case-insensitive search over names and descriptions.
  static List<IconEntry> search(String query, {IconCategory? category}) {
    final q = query.trim().toLowerCase();
    return icons.where((e) {
      if (category != null && e.category != category) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
    }).toList();
  }
}
