import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'dart:io';

import '../../models/status_item.dart';
import '../../providers/status_provider.dart';

class VideoPreviewScreen extends StatefulWidget {
  final StatusItem item;

  const VideoPreviewScreen({super.key, required this.item});

  @override
  State<VideoPreviewScreen> createState() => _VideoPreviewScreenState();
}

class _VideoPreviewScreenState extends State<VideoPreviewScreen> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    if (widget.item.isSaved && widget.item.localPath != null) {
      _videoPlayerController = VideoPlayerController.file(File(widget.item.localPath!));
    } else {
      // NOTE: VideoPlayer needs a compatible URI or file. Since it's SAF, we might need a caching mechanism.
      // For now, if we can parse the SAF Uri natively, we will try. Often we need to copy to a temp file first.
      // For demonstration, we attempt standard network parse (some plugins accept content:// uris).
      _videoPlayerController = VideoPlayerController.networkUrl(widget.item.uri);
    }
    
    await _videoPlayerController.initialize();
    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController,
      autoPlay: true,
      looping: true,
      showControls: true,
      materialProgressColors: ChewieProgressColors(
        playedColor: Colors.tealAccent,
        handleColor: Colors.teal,
        backgroundColor: Colors.grey,
        bufferedColor: Colors.white54,
      ),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Video Preview'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20),
      ),
      extendBodyBehindAppBar: true,
      body: Center(
        child: _chewieController != null && _chewieController!.videoPlayerController.value.isInitialized
            ? Chewie(controller: _chewieController!)
            : const CircularProgressIndicator(),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.black54,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (!widget.item.isSaved)
                IconButton(
                  icon: const Icon(Icons.download, color: Colors.white, size: 32),
                  onPressed: () async {
                    final provider = context.read<StatusProvider>();
                    final success = await provider.saveStatus(widget.item);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(success ? 'Saved successfully' : 'Failed to save')),
                      );
                    }
                  },
                ),
              if (widget.item.isSaved)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent, size: 32),
                  onPressed: () async {
                    final provider = context.read<StatusProvider>();
                    final success = await provider.deleteStatus(widget.item);
                    if (success && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white, size: 32),
                onPressed: () {
                  context.read<StatusProvider>().shareStatus(widget.item);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
