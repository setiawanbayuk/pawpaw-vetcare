import 'package:flutter/material.dart';

typedef SelectorFilter<T> = bool Function(T item, String query);

/// Bottom sheet dengan kolom pencarian untuk memilih satu item.
Future<T?> showSelectorBottomSheet<T>({
  required BuildContext context,
  required String searchHint,
  required List<T> items,
  required String Function(T) labelBuilder,
  String Function(T)? subtitleBuilder,
  SelectorFilter<T>? filter,
  String emptyMessage = 'Tidak ditemukan. Coba kata kunci lain.',
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      String query = '';
      return StatefulBuilder(
        builder: (context, setModalState) {
          final lowerQuery = query.toLowerCase();
          final filtered = items.where((item) {
            if (lowerQuery.isEmpty) return true;
            if (filter != null) return filter(item, lowerQuery);
            return labelBuilder(item).toLowerCase().contains(lowerQuery);
          }).toList();

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.55,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: searchHint,
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: (value) {
                          setModalState(() => query = value);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty)
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              emptyMessage,
                              style: TextStyle(color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(height: 0),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final subtitle = subtitleBuilder?.call(item);
                            return ListTile(
                              title: Text(labelBuilder(item)),
                              subtitle: subtitle != null ? Text(subtitle) : null,
                              onTap: () => Navigator.of(context).pop(item),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

/// Field form yang membuka bottom sheet saat diketuk — gaya seragam dengan TextField lain.
class SelectorFormField<T> extends FormField<T> {
  SelectorFormField({
    super.key,
    required String label,
    required IconData prefixIcon,
    required String placeholder,
    required Future<T?> Function() onSelect,
    required String Function(T) displayBuilder,
    void Function(T)? onChanged,
    super.initialValue,
    super.validator,
    super.onSaved,
    super.enabled,
  }) : super(
          builder: (state) {
            final displayText =
                state.value != null ? displayBuilder(state.value as T) : null;

            return InkWell(
              onTap: !enabled
                  ? null
                  : () async {
                      final selected = await onSelect();
                      if (selected != null) {
                        state.didChange(selected);
                        onChanged?.call(selected);
                      }
                    },
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: label,
                  prefixIcon: Icon(prefixIcon),
                  suffixIcon: const Icon(Icons.arrow_drop_down),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  errorText: state.errorText,
                ),
                child: Text(
                  displayText ?? placeholder,
                  style: TextStyle(
                    fontSize: 16,
                    color: displayText == null ? Colors.grey.shade600 : null,
                  ),
                ),
              ),
            );
          },
        );
}
