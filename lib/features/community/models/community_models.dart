class CommunityReply {
  const CommunityReply({
    required this.id,
    required this.userId,
    required this.userName,
    this.avatarUrl,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String text;
  final DateTime? createdAt;

  factory CommunityReply.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'] is Map ? json['user'] as Map : const {};
    return CommunityReply(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      userId:
          (json['userId'] ?? userObj['id'])?.toString() ?? '',
      userName: (json['userName'] ?? json['name'] ?? userObj['name'])
              ?.toString() ??
          'Learner',
      avatarUrl:
          (json['avatar_url'] ?? userObj['avatar_url'])?.toString(),
      text: json['text']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.type,
    this.courseId,
    this.courseName,
    this.category,
    required this.content,
    required this.authorId,
    required this.authorName,
    this.authorAvatarUrl,
    this.likes = const [],
    this.dislikes = const [],
    this.replies = const [],
    this.createdAt,
  });

  final String id;
  final String type;
  final int? courseId;
  final String? courseName;
  final String? category;
  final String content;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final List<String> likes;
  final List<String> dislikes;
  final List<CommunityReply> replies;
  final DateTime? createdAt;

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final author = json['author'] is Map ? json['author'] as Map : const {};
    final likesRaw = json['likes'];
    final dislikesRaw = json['dislikes'];
    final repliesRaw = json['replies'];

    return CommunityPost(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'global',
      courseId: (json['courseId'] as num?)?.toInt(),
      courseName: json['courseName']?.toString(),
      category: json['category']?.toString(),
      content: json['content']?.toString() ?? '',
      authorId:
          (json['userId'] ?? author['id'])?.toString() ?? '',
      authorName: author['name']?.toString() ?? 'Learner',
      authorAvatarUrl: author['avatar_url']?.toString(),
      likes: likesRaw is List
          ? likesRaw.map((e) => e.toString()).toList()
          : const [],
      dislikes: dislikesRaw is List
          ? dislikesRaw.map((e) => e.toString()).toList()
          : const [],
      replies: repliesRaw is List
          ? repliesRaw
              .whereType<Map<String, dynamic>>()
              .map(CommunityReply.fromJson)
              .toList()
          : const [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class CourseRoomStat {
  const CourseRoomStat({
    required this.courseId,
    required this.courseName,
    required this.postCount,
    required this.isEnrolled,
  });

  final int courseId;
  final String courseName;
  final int postCount;
  final bool isEnrolled;

  factory CourseRoomStat.fromJson(Map<String, dynamic> json) {
    return CourseRoomStat(
      courseId: (json['courseId'] as num?)?.toInt() ?? 0,
      courseName: json['courseName']?.toString() ?? 'Course Room',
      postCount: (json['postCount'] as num?)?.toInt() ?? 0,
      isEnrolled: json['isEnrolled'] == true,
    );
  }
}
