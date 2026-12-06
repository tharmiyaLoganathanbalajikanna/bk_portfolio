import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openPortfolioLink(BuildContext context, String value) async {
  try {
    final url = Uri.base.resolve(value);
    if (value.isNotEmpty &&
        ['http', 'https', 'mailto', 'tel'].contains(url.scheme) &&
        await launchUrl(url, webOnlyWindowName: '_blank')) {
      return;
    }
  } catch (_) {
    // The browser can reject a URL when no application is available.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Unable to open this link.')));
  }
}

class PortfolioImage extends StatelessWidget {
  const PortfolioImage(
    this.url, {
    super.key,
    required this.label,
    this.fit = BoxFit.cover,
  });
  final String url;
  final String label;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => url.isEmpty
      ? const Center(child: Icon(Icons.image_outlined, size: 48))
      : Image.network(
          Uri.base.resolve(url).toString(),
          semanticLabel: label,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) =>
              const Center(child: Icon(Icons.broken_image_outlined)),
        );
}
