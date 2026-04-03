import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'dart:typed_data';

import '../../models/status_item.dart';
import '../../providers/status_provider.dart';

class ImagePreviewScreen extends StatelessWidget {
  final StatusItem item;

  const ImagePreviewScreen({super.key, required this.item});

  Future<Uint8List?> _getImageBytes() async {
    if (item.localPath != null) {
      final file = File(item.localPath!);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Image Preview'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20),
      ),
      extendBodyBehindAppBar: true,
      body: FutureBuilder<Uint8List?>(
        future: _getImageBytes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text("Failed to load image", style: TextStyle(color: Colors.white)));
          }

          return PhotoView(
            imageProvider: MemoryImage(snapshot.data!),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            heroAttributes: PhotoViewHeroAttributes(tag: item.uri.toString()),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.black54,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (!item.isSaved)
                IconButton(
                  icon: const Icon(Icons.download, color: Colors.white, size: 32),
                  onPressed: () async {
                    final provider = context.read<StatusProvider>();
                    final success = await provider.saveStatus(item);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(success ? 'Saved successfully' : 'Failed to save')),
                      );
                    }
                  },
                ),
              if (item.isSaved)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent, size: 32),
                  onPressed: () async {
                    final provider = context.read<StatusProvider>();
                    final success = await provider.deleteStatus(item);
                    if (success && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white, size: 32),
                onPressed: () {
                  context.read<StatusProvider>().shareStatus(item);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
