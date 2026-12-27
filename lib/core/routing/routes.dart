/// Paths of every screen. Features link to each other through these, so they
/// never need to import one another.
abstract final class Routes {
  static const signIn = '/sign-in';
  static const home = '/';
  static const search = '/search';
  static const calendar = '/calendar';
  static const photos = '/photos';
  static const analytics = '/analytics';
  static const people = '/people';
  static const constellation = '/people/constellation';
  static const storylines = '/storylines';
  static const connections = '/connections';
  static const tags = '/tags';
  static const trash = '/trash';
  static const settings = '/settings';

  static String tagged(String tag) => '/tagged/${Uri.encodeComponent(tag)}';
  static String person(String id) => '/people/$id';
  static String storyline(String id) => '/storylines/$id';
  static String entry(String id) => '/entries/$id';
  static String editEntry(String id) => '/entries/$id/edit';
  static String history(String id) => '/entries/$id/history';

  /// A new entry, dated today or on [day].
  static String newEntry([DateTime? day]) => day == null
      ? '/entries/new'
      : '/entries/new?date=${day.toIso8601String().substring(0, 10)}';
}
