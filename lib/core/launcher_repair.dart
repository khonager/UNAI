import 'course.dart';
import 'sources.dart';

/// Only these three invented files are used by the launcher exercise.
const screenFile = 'project_screen.dart';
const preferencesFile = 'channel_preferences.dart';
const catalogFile = 'release_catalog.dart';

const launcherRoles = {
  screenFile: 'Forwards the project ID, display name and tap.',
  preferencesFile: 'Reads and saves the chosen channel.',
  catalogFile: 'Lists the available release channels.',
};

const launcherFiles = {
  screenFile: '''import 'channel_preferences.dart';
import 'release_catalog.dart';

void onTap(Preferences prefs, String projectId,
    String displayName, String choice) {
  if (channels.contains(choice)) {
    prefs.save(projectId, displayName, choice);
  }
}''',
  preferencesFile: '''class Preferences {
  Preferences(this.values);
  final Map<String, String> values;

  String read(String projectId, String displayName) {
    return values['channel'] ?? 'Stable';
  }

  void save(String projectId, String displayName, String choice) {
    values['channel'] = choice;
  }
}''',
  catalogFile: '''const channels = [
  'Stable',
  'Development',
];''',
};

final launcherProject = Course.build(
  'Launcher repair',
  'Built-in reading project',
  launcherFiles.entries.map((file) => SourceFile(file.key, file.value)),
);

enum RepairCheck {
  readSyntax(
    'Check the read key. Enter one supported expression inside the brackets.',
  ),
  writeSyntax(
    'Check the write key. Enter one supported expression inside the brackets.',
  ),
  restore(
    'After reopening, Sketchpad lost its choice. Do both keys lead to the same entry?',
  ),
  shared('Puzzlebox changed too. Which part of each key can vary by project?'),
  collision(
    'Two projects named Studio share a choice. Names can repeat or change.',
  ),
  independent(
    'Changing one project still affects the other. Trace both map accesses.',
  ),
  passed(
    'Both projects keep their own choices after reopening, even with matching names.',
  );

  const RepairCheck(this.message);
  final String message;
}

const maxKeyLength = 48;

typedef _Project = ({String id, String name});

/// A finite vocabulary, never Dart evaluation. A quoted interpolation is an
/// alias for a fixed operation. No submitted text becomes a storage key.
enum _Key {
  shared,
  id,
  label,
  prefixedId,
  prefixedName;

  static _Key? parse(String input) {
    if (input.length > maxKeyLength ||
        input.contains('\n') ||
        input.contains('\r')) {
      return null;
    }
    final text = input.trim();
    if (text == 'projectId') return id;
    if (text == 'displayName') return label;
    if (text.length < 2 ||
        (text[0] != "'" && text[0] != '"') ||
        !text.endsWith(text[0])) {
      return null;
    }
    return switch (text.substring(1, text.length - 1)) {
      'channel' => shared,
      r'$projectId' || r'${projectId}' => id,
      r'$displayName' || r'${displayName}' => label,
      r'channel:$projectId' || r'channel:${projectId}' => prefixedId,
      r'channel:$displayName' || r'channel:${displayName}' => prefixedName,
      _ => null,
    };
  }

  String forProject(_Project project) => switch (this) {
    shared => 'channel',
    id => project.id,
    label => project.name,
    prefixedId => 'channel:${project.id}',
    prefixedName => 'channel:${project.name}',
  };
}

class _Preferences {
  const _Preferences(this.values, this.readKey, this.writeKey);

  final Map<String, String> values;
  final _Key readKey;
  final _Key writeKey;

  String read(_Project project) =>
      values[readKey.forProject(project)] ?? 'Stable';

  void save(_Project project, String choice) {
    values[writeKey.forProject(project)] = choice;
  }
}

/// Every attempt starts with fresh maps. Reopening reuses the map alone.
RepairCheck checkRepair(String read, String write) {
  final readKey = _Key.parse(read);
  if (readKey == null) return RepairCheck.readSyntax;
  final writeKey = _Key.parse(write);
  if (writeKey == null) return RepairCheck.writeSyntax;

  for (final sameName in [false, true]) {
    final a = (id: 'p17', name: sameName ? 'Studio' : 'Sketchpad');
    final b = (id: 'p42', name: sameName ? 'Studio' : 'Puzzlebox');
    final values = <String, String>{};
    final fresh = _Preferences(values, readKey, writeKey);
    if (fresh.read(a) != 'Stable' || fresh.read(b) != 'Stable') {
      return RepairCheck.independent;
    }
    fresh.save(a, 'Development');
    final reopened = _Preferences(values, readKey, writeKey);
    if (reopened.read(a) != 'Development') return RepairCheck.restore;
    if (reopened.read(b) != 'Stable') {
      return sameName ? RepairCheck.collision : RepairCheck.shared;
    }
    reopened.save(b, 'Development');
    reopened.save(a, 'Stable');
    if (fresh.read(a) != 'Stable' || fresh.read(b) != 'Development') {
      return RepairCheck.independent;
    }
    reopened.save(b, 'Stable');
    if (fresh.read(a) != 'Stable' || fresh.read(b) != 'Stable') {
      return RepairCheck.independent;
    }
  }
  return RepairCheck.passed;
}
