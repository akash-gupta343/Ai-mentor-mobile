class VoiceOption {
  const VoiceOption({
    required this.voiceId,
    required this.name,
    required this.gender,
    required this.language,
    required this.accent,
    required this.description,
  });

  final String voiceId;
  final String name;
  final String gender;
  final String language;
  final String accent;
  final String description;

  factory VoiceOption.fromJson(Map<String, dynamic> json) {
    return VoiceOption(
      voiceId: json['voice_id']?.toString() ?? 'en-US-GuyNeural',
      name: json['name']?.toString() ?? 'Voice',
      gender: json['gender']?.toString() ?? '',
      language: json['language']?.toString() ?? 'English',
      accent: json['accent']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }
}

class AiVideoJobResponse {
  const AiVideoJobResponse({
    required this.status,
    this.jobId,
    this.videoUrl,
    this.transcriptName,
    this.message,
    this.error,
  });

  final String status;
  final String? jobId;
  final String? videoUrl;
  final String? transcriptName;
  final String? message;
  final String? error;

  bool get isReady =>
      status == 'ready' ||
      status == 'completed' ||
      (videoUrl != null && videoUrl!.isNotEmpty);

  bool get isFailed => status == 'failed' || status == 'error';

  factory AiVideoJobResponse.fromJson(Map<String, dynamic> json) {
    final directUrl = json['videoUrl']?.toString();
    final cloudinaryUrl = json['cloudinary_url']?.toString();
    final localUrl = json['local_video_url']?.toString();
    final resolvedVideoUrl = (directUrl != null && directUrl.isNotEmpty)
        ? directUrl
        : ((cloudinaryUrl != null && cloudinaryUrl.isNotEmpty)
            ? cloudinaryUrl
            : localUrl);

    final rawTranscript =
        json['transcriptName'] ?? json['transcript_name'] ?? json['text_file'];

    final rawStatus = json['status']?.toString();
    final status = rawStatus ??
        ((resolvedVideoUrl != null && resolvedVideoUrl.isNotEmpty)
            ? 'ready'
            : 'processing');

    return AiVideoJobResponse(
      status: status,
      jobId: json['jobId']?.toString(),
      videoUrl: resolvedVideoUrl,
      transcriptName: rawTranscript?.toString(),
      message: json['message']?.toString(),
      error: json['error']?.toString(),
    );
  }
}

class TranscriptCue {
  const TranscriptCue({
    required this.index,
    required this.text,
    required this.startSeconds,
    required this.endSeconds,
  });

  final int index;
  final String text;
  final double startSeconds;
  final double endSeconds;

  static List<TranscriptCue> buildFromText(
    String rawText, {
    double totalDurationSeconds = 90,
  }) {
    final normalized = rawText.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return const [];

    final sentences = normalized
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (sentences.isEmpty) return const [];

    final effectiveDuration =
        totalDurationSeconds > 5 ? totalDurationSeconds : 60.0;
    final totalWords = sentences.fold<int>(
      0,
      (sum, s) => sum + s.split(' ').length,
    );

    final cues = <TranscriptCue>[];
    var cursor = 0.0;
    for (var i = 0; i < sentences.length; i++) {
      final words = sentences[i].split(' ').length;
      final weight = totalWords > 0 ? words / totalWords : 1 / sentences.length;
      final span = effectiveDuration * weight;
      final end = (i == sentences.length - 1)
          ? effectiveDuration
          : cursor + span;
      cues.add(
        TranscriptCue(
          index: i,
          text: sentences[i],
          startSeconds: cursor,
          endSeconds: end,
        ),
      );
      cursor = end;
    }
    return cues;
  }
}
