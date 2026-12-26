import 'package:material_ui/material_ui.dart';

String reviewDate(BuildContext context, DateTime stamp) {
  final local = stamp.toLocal();
  final format = MaterialLocalizations.of(context);
  final hour = TimeOfDay.fromDateTime(local).format(context);
  return '${format.formatMediumDate(local)} · $hour';
}
