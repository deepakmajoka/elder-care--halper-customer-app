import 'package:flutter/material.dart';

import '../core/constants/api_constants.dart';

class ProofPhotoViewer extends StatelessWidget {
  final String photoUrl;
  final String caption;

  const ProofPhotoViewer({
    super.key,
    required this.photoUrl,
    this.caption = '',
  });

  static void open(
    BuildContext context, {
    required String photoUrl,
    String caption = '',
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ProofPhotoViewer(
          photoUrl: photoUrl,
          caption: caption,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullUrl = ApiConstants.resolveAssetUrl(photoUrl);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          caption.isNotEmpty ? caption : 'Uploaded Proof',
          style: const TextStyle(color: Colors.white, fontSize: 16),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Image.network(
              fullUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const CircularProgressIndicator(color: Colors.white);
              },
              errorBuilder: (context, error, stackTrace) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 56,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Unable to load proof image.',
                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
