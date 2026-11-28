import 'package:material_ui/material_ui.dart';

/// Lets the player choose All or one offered book.
///
/// An empty string means All. Null means the sheet was dismissed.
Future<String?> showBookChooser(BuildContext context, List<String> books) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                'Choose a book',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              key: const Key('book-all'),
              title: const Text('All'),
              onTap: () => Navigator.of(context).pop(''),
            ),
            ListTile(
              key: const Key('book-ot'),
              title: const Text('Old Testament'),
              onTap: () => Navigator.of(context).pop('ot'),
            ),
            ListTile(
              key: const Key('book-nt'),
              title: const Text('New Testament'),
              onTap: () => Navigator.of(context).pop('nt'),
            ),
            for (final book in books)
              ListTile(
                key: Key('book-$book'),
                title: Text(book),
                onTap: () => Navigator.of(context).pop(book),
              ),
          ],
        ),
      );
    },
  );
}
