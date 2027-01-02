import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../../theme/photo_avatar.dart';
import '../../theme/svg_icon.dart';
import 'shop_link.dart';

/// Offers a shop's link to copy or send.
Future<void> showShareShop(
  BuildContext context, {
  required String shopId,
  required String name,
  String? photoUrl,
}) {
  final link = ShopLink.of(shopId).toString();
  final message = '${context.tr('See this shop on uni+flow')}: $name\n$link';
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) {
      var copied = false;
      return StatefulBuilder(
        builder: (context, setState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PhotoAvatar(
                  url: photoUrl,
                  radius: 36,
                  child: const SvgIcon(SvgIcon.shop, size: 30),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                context.tr('Anyone signed in to uni+flow can open this link.'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              SelectableText(link, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  if (context.mounted) setState(() => copied = true);
                },
                icon: Icon(
                  copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 18,
                ),
                label: Text(context.tr(copied ? 'Copied' : 'Copy link')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.https('wa.me', '/', {'text': message}),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const SvgIcon('chat_2', size: 18),
                label: Text(context.tr('Send on WhatsApp')),
              ),
              TextButton.icon(
                onPressed: () async {
                  try {
                    await SharePlus.instance.share(ShareParams(text: message));
                  } catch (_) {
                    await Clipboard.setData(ClipboardData(text: link));
                    if (context.mounted) setState(() => copied = true);
                  }
                },
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(context.tr('More options')),
              ),
            ],
          ),
        ),
      );
    },
  );
}
