import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/gateway_client.dart';
import '../../../core/network/json_read.dart';
import '../../trips/domain/trips.dart';
import '../domain/community.dart';

/// Plain client for direct Cloudinary uploads (no gateway auth headers).
final uploadClientProvider = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
    ),
  ),
);

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => CommunityRepositoryImpl(
    ref.watch(gatewayClientProvider),
    ref.watch(uploadClientProvider),
  ),
);

const _base = '/api/social';
const maxPostImages = 4;

/// Photo types social-service accepts, by file extension.
bool isPostableImage(String path) {
  final ext = path.split('.').last.toLowerCase();
  return const {'jpg', 'jpeg', 'png', 'webp', 'avif'}.contains(ext);
}

PostAuthor _author(Map<String, dynamic>? json) => PostAuthor(
  id: readString(json?['id']),
  name: readString(json?['name'], 'TripSense'),
  avatarUrl: readText(json?['avatar']),
  isFollowing: readBool(json?['isFollowing']),
);

SocialPost postFromJson(Map<String, dynamic> json) {
  final trip = readMap(json['trip']);
  return SocialPost(
    id: readString(json['id']),
    type: PostType.parse(json['type']),
    author: _author(readMap(json['author'])),
    content: readString(json['content']),
    createdAt: readDate(json['createdAt']) ?? DateTime.now(),
    mediaUrls: readStrings(json['mediaUrls']),
    trip: trip == null
        ? null
        : SharedTrip(
            name: readString(trip['name']),
            destinationName: readString(trip['destinationName']),
            coverImageUrl: readText(trip['coverImageUrl']),
            dayCount: readInt(trip['dayCount']),
            itemCount: readInt(trip['itineraryItemCount']),
            highlights: [
              for (final h in readMaps(trip['highlights']))
                readString(h['title']),
            ],
          ),
    likeCount: readInt(json['likeCount']) ?? 0,
    commentCount: readInt(json['commentCount']) ?? 0,
    isLiked: readBool(json['isLiked']),
    isSaved: readBool(json['isSaved']),
  );
}

String? _clock(Object? raw) {
  final text = readText(raw);
  return text == null || text.length < 5 ? null : text.substring(0, 5);
}

List<SharedTripDay> sharedDaysFromJson(Map<String, dynamic>? snapshot) => [
  for (final day in readMaps(snapshot?['days']))
    SharedTripDay(
      number: readInt(day['dayNumber']) ?? 0,
      date: readDate(day['date']),
      stops: [
        for (final item in readMaps(day['items']))
          SharedTripStop(
            title: readString(item['title']),
            type: parseItemType(item['type']),
            startTime: _clock(item['startTime']),
            endTime: _clock(item['endTime']),
            placeName: readText(item['placeName']),
          ),
      ],
    ),
];

PostComment commentFromJson(Map<String, dynamic> json) => PostComment(
  id: readString(json['id']),
  parentId: readText(json['parentId']),
  author: _author(readMap(json['author'])),
  content: readString(json['content']),
  createdAt: readDate(json['createdAt']) ?? DateTime.now(),
  likeCount: readInt(json['likeCount']) ?? 0,
  isLiked: readBool(json['isLiked']),
  replyToName: readText(json['replyToAuthorName']),
);

class CommunityRepositoryImpl implements CommunityRepository {
  CommunityRepositoryImpl(this._dio, this._upload);

  final Dio _dio;
  final Dio _upload;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      readMap(r.data?['data']) ?? const {};

  String _post(String id) => '$_base/posts/${Uri.encodeComponent(id)}';

  @override
  Future<PostsPage> feed({
    FeedFilter filter = FeedFilter.all,
    int page = 0,
    int size = 10,
    String? userId,
  }) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/posts',
      queryParameters: {
        'page': page,
        'size': size,
        'type': filter.apiValue,
        'userId': ?userId,
      },
    );
    final data = _data(response);
    return PostsPage(
      items: [for (final p in readMaps(data['items'])) postFromJson(p)],
      page: readInt(data['page']) ?? page,
      hasMore: readBool(data['hasMore']),
      total: readInt(data['total']),
    );
  });

  @override
  Future<SocialPost> post(String postId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(_post(postId));
    return postFromJson(_data(response));
  });

  Future<List<Map<String, dynamic>>> _uploadImages(List<File> images) async {
    final signatureResponse = await _dio.post<Map<String, dynamic>>(
      '$_base/media/upload-signature',
      data: {'resourceType': 'image'},
    );
    final sig = _data(signatureResponse);
    final media = <Map<String, dynamic>>[];
    for (var i = 0; i < images.length; i++) {
      final signature = readString(sig['signature']);
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(images[i].path),
        'api_key': readString(sig['apiKey']),
        'timestamp': '${sig['timestamp']}',
        'signature': signature,
        if (signature.length == 64) 'signature_algorithm': 'sha256',
        'folder': readString(sig['folder']),
      });
      final response = await _upload.post<Map<String, dynamic>>(
        'https://api.cloudinary.com/v1_1/${readString(sig['cloudName'])}/image/upload',
        data: form,
      );
      final data = response.data ?? const {};
      media.add({
        'publicId': data['public_id'],
        'secureUrl': data['secure_url'],
        'resourceType': 'image',
        'format': data['format'],
        'width': data['width'],
        'height': data['height'],
        'sortOrder': i,
      });
    }
    return media;
  }

  @override
  Future<SocialPost> createPost(
    String content,
    List<File> images,
    String idempotencyKey,
  ) => guardApi(() async {
    final media = images.isEmpty
        ? const <Map<String, dynamic>>[]
        : await _uploadImages(images);
    final response = await _dio.post<Map<String, dynamic>>(
      '$_base/posts',
      data: {'content': content.trim(), if (media.isNotEmpty) 'media': media},
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return postFromJson(_data(response));
  });

  @override
  Future<SocialPost> updatePost(String postId, String content) =>
      guardApi(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          _post(postId),
          data: {'content': content.trim()},
        );
        return postFromJson(_data(response));
      });

  @override
  Future<void> deletePost(String postId) =>
      guardApi(() => _dio.delete<Object?>(_post(postId)));

  @override
  Future<({bool liked, int count})> setLike(
    String postId, {
    required bool like,
  }) => guardApi(() async {
    final response = await _dio.request<Map<String, dynamic>>(
      '${_post(postId)}/likes',
      options: Options(method: like ? 'POST' : 'DELETE'),
    );
    final data = _data(response);
    return (
      liked: readBool(data['liked'], fallback: like),
      count: readInt(data['likeCount']) ?? 0,
    );
  });

  @override
  Future<void> setSaved(String postId, {required bool saved}) => guardApi(
    () => _dio.request<Object?>(
      '${_post(postId)}/save',
      options: Options(method: saved ? 'PUT' : 'DELETE'),
    ),
  );

  @override
  Future<List<PostComment>> comments(String postId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${_post(postId)}/comments',
    );
    return [
      for (final c in readMaps(response.data?['data'])) commentFromJson(c),
    ];
  });

  @override
  Future<PostComment> addComment(
    String postId,
    String content, {
    String? parentId,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_post(postId)}/comments',
      data: {'content': content.trim(), 'parentId': ?parentId},
    );
    return commentFromJson(_data(response));
  });

  @override
  Future<({bool liked, int count})> setCommentLike(
    String postId,
    String commentId, {
    required bool like,
  }) => guardApi(() async {
    final response = await _dio.request<Map<String, dynamic>>(
      '${_post(postId)}/comments/${Uri.encodeComponent(commentId)}/likes',
      options: Options(method: like ? 'POST' : 'DELETE'),
    );
    final data = _data(response);
    return (
      liked: readBool(data['liked'], fallback: like),
      count: readInt(data['likeCount']) ?? 0,
    );
  });

  @override
  Future<PostsPage> savedTripShares({String? cursor}) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/me/saved-posts',
      queryParameters: {'type': 'TRIP_SHARE', 'size': 20, 'cursor': ?cursor},
    );
    final data = _data(response);
    final next = readText(data['nextCursor']);
    return PostsPage(
      items: [
        for (final item in readMaps(data['items']))
          if (readMap(item['post']) case final post?) postFromJson(post),
      ],
      page: 0,
      hasMore: next != null,
      nextCursor: next,
    );
  });

  @override
  Future<List<SuggestedCreator>> suggestedCreators() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/creators/suggested',
    );
    return [
      for (final c in readMaps(response.data?['data']))
        SuggestedCreator(
          id: readString(c['id']),
          name: readString(c['name']),
          avatarUrl: readText(c['avatar']),
          niche: readText(c['niche']),
          followerCount: readInt(c['followerCount']) ?? 0,
          isFollowing: readBool(c['isFollowing']),
        ),
    ];
  });

  @override
  Future<bool> setFollow(String userId, {required bool follow}) =>
      guardApi(() async {
        final response = await _dio.request<Map<String, dynamic>>(
          '$_base/users/${Uri.encodeComponent(userId)}/follow',
          options: Options(method: follow ? 'POST' : 'DELETE'),
        );
        return readBool(_data(response)['following'], fallback: follow);
      });

  @override
  Future<List<TrendingDestination>> trendingDestinations() =>
      guardApi(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_base/destinations/trending',
        );
        return [
          for (final d in readMaps(response.data?['data']))
            TrendingDestination(
              id: readString(d['id']),
              name: readString(d['name']),
              imageUrl: readText(d['imageUrl']),
              shareCount: readInt(d['shareCount']) ?? 0,
            ),
        ];
      });

  @override
  Future<DestinationWeather?> weather(String cityId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/weather',
      queryParameters: {'cityId': cityId},
    );
    final data = readMap(response.data?['data']);
    if (data == null) return null;
    return DestinationWeather(
      cityName: readString(data['cityName']),
      temperature: data['temperature'] is num ? data['temperature'] as num : 0,
      condition: readString(data['condition']),
      humidity: readInt(data['humidity']),
      tempRange: readText(data['tempRange']),
    );
  });

  @override
  Future<TripSharePreview> previewTripShare(String tripId) =>
      guardApi(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '$_base/trip-shares/preview',
          data: {'tripId': tripId},
        );
        final data = _data(response);
        final snapshot = readMap(data['snapshot']);
        final summary = readMap(snapshot?['summary']);
        return TripSharePreview(
          name: readString(summary?['name']),
          destinationName: readString(summary?['destinationName']),
          dayCount: readInt(summary?['dayCount']) ?? 0,
          itemCount: readInt(summary?['itineraryItemCount']) ?? 0,
          fingerprint: readString(data['snapshotFingerprint']),
          warnings: readStrings(data['warnings']),
          days: sharedDaysFromJson(snapshot),
        );
      });

  @override
  Future<SharedItinerary> sharedItinerary(String postId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/trip-shares/${Uri.encodeComponent(postId)}',
    );
    final data = _data(response);
    final publication = readMap(data['publication']);
    return SharedItinerary(
      days: publication == null ? null : sharedDaysFromJson(publication),
      sourceTripId: readText(data['sourceTripId']),
    );
  });

  @override
  Future<void> republishItinerary(
    String postId,
    String fingerprint,
    String idempotencyKey,
  ) => guardApi(
    () => _dio.put<Object?>(
      '$_base/trip-shares/${Uri.encodeComponent(postId)}/publication',
      data: {
        'expectedSnapshotFingerprint': fingerprint,
        'consentVersion': 'PUBLIC_TRIP_V1',
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
  );

  @override
  Future<SocialPost> shareTrip({
    required String tripId,
    required String caption,
    required PostVisibility visibility,
    required String fingerprint,
    required String idempotencyKey,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_base/trip-shares',
      data: {
        'tripId': tripId,
        'caption': caption.trim(),
        'visibility': visibility.apiValue,
        'expectedSnapshotFingerprint': fingerprint,
        'consentVersion': 'PUBLIC_TRIP_V1',
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return postFromJson(_data(response));
  });

  @override
  Future<ImportedTrip> importTrip({
    required String postId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required String idempotencyKey,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/trips/imports/community-shares/${Uri.encodeComponent(postId)}',
      data: {
        'name': name.trim(),
        'startDate': formatApiDate(startDate),
        'endDate': formatApiDate(endDate),
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final data = _data(response);
    return ImportedTrip(
      tripId: readString(data['tripId']),
      name: readString(data['name']),
    );
  });

  @override
  Future<void> reportComment(String postId, String commentId, String reason) =>
      guardApi(
        () => _dio.post<Object?>(
          '${_post(postId)}/comments/${Uri.encodeComponent(commentId)}/reports',
          data: {'reason': reason},
        ),
      );

  @override
  Future<void> updateVisibility(String postId, PostVisibility visibility) =>
      guardApi(
        () => _dio.patch<Object?>(
          '${_post(postId)}/visibility',
          data: {'visibility': visibility.apiValue},
        ),
      );

  @override
  Future<void> reportPost(String postId, String reason, {String? details}) =>
      guardApi(
        () => _dio.post<Object?>(
          '${_post(postId)}/reports',
          data: {'reason': reason, 'details': ?details},
        ),
      );
}
