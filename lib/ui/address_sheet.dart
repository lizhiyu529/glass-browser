import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../browser/url_input.dart';
import 'theme.dart';

/// The search / address sheet. It is a solid surface on purpose: text entry
/// inside a refractive card would double-refract and blur its own content.
class AddressSheet extends StatefulWidget {
  const AddressSheet({
    super.key,
    required this.initialText,
    required this.onSubmit,
  });

  final String initialText;
  final ValueChanged<String> onSubmit;

  @override
  State<AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<AddressSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _focusNode.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit(String value) {
    if (value.trim().isEmpty) {
      return;
    }
    Navigator.of(context).pop();
    widget.onSubmit(value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTextField(
            controller: _controller,
            focusNode: _focusNode,
            placeholder: 'Search or enter address',
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            autocorrect: false,
            enableSuggestions: false,
            prefixIcon: const Icon(
              CupertinoIcons.search,
              size: 18,
              color: CupertinoColors.systemGrey,
            ),
            height: 48,
            onSubmitted: _submit,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  icon: const Icon(CupertinoIcons.globe, size: 17),
                  label: 'Open site',
                  onTap: () => _submit(UrlInput.normalize(_controller.text)),
                  style: GlassButtonStyle.prominent,
                  tintColor: kAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Type a domain to open it, or any words to search.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: CupertinoColors.systemGrey.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }
}
