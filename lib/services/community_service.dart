import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/firebase_guard.dart';
import '../models/community/user_profile_model.dart';
import '../models/community/community_model.dart';
import '../models/community/community_post_model.dart';
import '../models/community/chat_message_model.dart';
import '../models/community/community_notification_model.dart';

class CommunityService {
  /// [firestore] dan [currentUid] bisa diganti untuk test.
  CommunityService({FirebaseFirestore? firestore, String? Function()? currentUid})
      : _firestoreOverride = firestore,
        _uidOverride = currentUid;

  final FirebaseFirestore? _firestoreOverride;
  final String? Function()? _uidOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;
  String? get _uid => _uidOverride != null ? _uidOverride() : FirebaseGuard.currentUid;
  bool get _cloudReady => _firestoreOverride != null || FirebaseGuard.isReady;

  // Koleksi Firestore bersama untuk fitur komunitas
  static const String communitiesCollection = 'communities';
  static const String postsCollection = 'community_posts';
  static const String commentsCollection = 'community_comments';
  static const String publicProfilesCollection = 'public_profiles';
  static const String friendRequestsCollection = 'friend_requests';
  static const String chatsCollection = 'chats';
  static const String notificationsCollection = 'community_notifications';

  CollectionReference<Map<String, dynamic>> get _communities =>
      _db.collection(communitiesCollection);
  CollectionReference<Map<String, dynamic>> get _posts => _db.collection(postsCollection);
  CollectionReference<Map<String, dynamic>> get _comments => _db.collection(commentsCollection);

  CollectionReference<Map<String, dynamic>> get _publicProfiles =>
      _db.collection(publicProfilesCollection);
  CollectionReference<Map<String, dynamic>> get _friendRequests =>
      _db.collection(friendRequestsCollection);
  CollectionReference<Map<String, dynamic>> get _chats => _db.collection(chatsCollection);
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection(notificationsCollection);

  /// Simpan nama & foto pengguna ke profil publik, agar anggota lain bisa
  /// melihat siapa yang ada di komunitas. Email/telepon tidak ikut.
  Future<void> syncPublicProfile() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return;
    final profile = currentUserProfile;
    try {
      await _publicProfiles.doc(uid).set({
        'userId': uid,
        'displayName': profile.displayName,
        'searchName': profile.displayName.toLowerCase().trim(),
        'photoUrl': profile.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[CommunityService] Gagal menyimpan profil publik: $e');
    }
  }

  /// Ganti nama tampilan di Komunitas (profil lokal + profil publik).
  Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final p = currentUserProfile;
    _currentUserProfile = UserProfileModel(
      userId: p.userId,
      username: trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      displayName: trimmed,
      photoUrl: p.photoUrl,
      bio: p.bio,
      phoneOrEmail: p.phoneOrEmail,
      isOnline: p.isOnline,
      lastActive: DateTime.now(),
      createdAt: p.createdAt,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyUserProfile, jsonEncode(_currentUserProfile!.toJson()));
    await syncPublicProfile();
  }

  /// Nama & foto anggota komunitas dari profil publik mereka.
  Future<List<UserProfileModel>> getCommunityMembers(CommunityModel community) async {
    if (!_cloudReady || _uid == null) return [];
    final members = <UserProfileModel>[];
    for (final uid in community.memberIds) {
      try {
        final doc = await _publicProfiles.doc(uid).get();
        members.add(_profileFrom(uid, doc.data()));
      } catch (e) {
        debugPrint('[CommunityService] Gagal memuat anggota $uid: $e');
      }
    }
    // Admin selalu di urutan pertama.
    members.sort((a, b) => (b.userId == community.adminId ? 1 : 0)
        .compareTo(a.userId == community.adminId ? 1 : 0));
    return members;
  }

  /// Profil dari dokumen public_profiles (tanpa email / nomor telepon).
  UserProfileModel _profileFrom(String uid, Map<String, dynamic>? data, {String? fallbackName, String? fallbackPhoto}) {
    final name = (data?['displayName'] as String?)?.trim();
    final displayName = (name != null && name.isNotEmpty)
        ? name
        : (fallbackName?.isNotEmpty ?? false ? fallbackName! : 'Pengguna Muslim Habit');
    DateTime? lastActive;
    final ts = data?['updatedAt'];
    if (ts is Timestamp) lastActive = ts.toDate();
    return UserProfileModel(
      userId: uid,
      username: displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      displayName: displayName,
      photoUrl: (data?['photoUrl'] as String?) ?? fallbackPhoto ?? '',
      bio: '',
      phoneOrEmail: '',
      isOnline: false,
      lastActive: lastActive ?? DateTime.now(),
    );
  }

  Future<UserProfileModel> _loadProfile(String uid, {String? fallbackName, String? fallbackPhoto}) async {
    try {
      final doc = await _publicProfiles.doc(uid).get();
      return _profileFrom(uid, doc.data(), fallbackName: fallbackName, fallbackPhoto: fallbackPhoto);
    } catch (_) {
      return _profileFrom(uid, null, fallbackName: fallbackName, fallbackPhoto: fallbackPhoto);
    }
  }

  String _requireUid() {
    final uid = _uid;
    if (uid == null || !_cloudReady) {
      throw StateError('Silakan masuk ke akun terlebih dahulu.');
    }
    return uid;
  }

  static const String _prefKeyUserProfile = 'community_user_profile_v1';

  /// Kunci data contoh komunitas dari versi lama (disimpan lokal).
  static const List<String> _legacyLocalKeys = [
    'community_friends_v1',
    'community_list_v1',
    'community_posts_v1',
    'community_comments_v1',
    'community_chats_v1',
    'community_notifications_v1',
    'community_friend_requests_v1',
  ];

  UserProfileModel? _currentUserProfile;

  UserProfileModel get currentUserProfile {
    if (_currentUserProfile != null) return _currentUserProfile!;
    return _buildDefaultProfile(null);
  }

  /// Profil komunitas dari akun yang sedang masuk. Tanpa nama di Firebase
  /// (daftar dengan email), pakai nama & email yang disimpan saat login,
  /// bukan nama contoh.
  UserProfileModel _buildDefaultProfile(SharedPreferences? prefs) {
    final fbUser = FirebaseGuard.currentUser;
    final savedName = prefs?.getString('user_display_name') ?? '';
    final savedEmail = prefs?.getString('user_email_address') ?? '';
    final fbName = fbUser?.displayName ?? '';
    final displayName = fbName.isNotEmpty
        ? fbName
        : (savedName.isNotEmpty ? savedName : 'Sahabat Muslim');
    final email = (fbUser?.email?.isNotEmpty ?? false) ? fbUser!.email! : savedEmail;
    return UserProfileModel(
      userId: fbUser?.uid ?? 'my_user_001',
      username: displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      displayName: displayName,
      photoUrl: fbUser?.photoURL ?? '',
      bio: 'Istiqomah dalam ibadah dan kebaikan 🌿',
      phoneOrEmail: email,
      isOnline: true,
      lastActive: DateTime.now(),
    );
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final profileStr = prefs.getString(_prefKeyUserProfile);
    if (profileStr != null) {
      try {
        _currentUserProfile = UserProfileModel.fromJson(jsonDecode(profileStr));
      } catch (_) {}
    }
    // Profil contoh lama ('Ahmad Santoso') atau milik akun lain dibuat ulang.
    final uid = _uid;
    if (_currentUserProfile?.displayName == 'Ahmad Santoso' ||
        (uid != null && _currentUserProfile?.userId != uid)) {
      _currentUserProfile = null;
    }
    if (_currentUserProfile == null) {
      _currentUserProfile = _buildDefaultProfile(prefs);
      await prefs.setString(_prefKeyUserProfile, jsonEncode(_currentUserProfile!.toJson()));
    }

    await syncPublicProfile();

    // Seluruh data komunitas sekarang di Firestore: buang data contoh lama
    // yang pernah tersimpan di perangkat.
    for (final key in _legacyLocalKeys) {
      await prefs.remove(key);
    }
    for (final key in prefs.getKeys().where((k) => k.startsWith('chat_messages_')).toList()) {
      await prefs.remove(key);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 1. DATA TEMAN (FRIENDS)
  // ─────────────────────────────────────────────────────────────────────────────
  /// Permintaan pertemanan yang melibatkan pengguna ini (dikirim & diterima).
  Future<List<Map<String, dynamic>>> _myFriendRequests() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return [];
    final results = await Future.wait([
      _friendRequests.where('fromId', isEqualTo: uid).get(),
      _friendRequests.where('toId', isEqualTo: uid).get(),
    ]);
    return [
      for (final snap in results)
        for (final d in snap.docs) {...d.data(), 'requestId': d.id},
    ];
  }

  /// Teman = permintaan pertemanan yang sudah diterima, dari arah mana pun.
  Future<List<UserProfileModel>> getFriends() async {
    final uid = _uid;
    if (uid == null) return [];
    try {
      final accepted = (await _myFriendRequests()).where((r) => r['status'] == 'accepted');
      final friends = <UserProfileModel>[];
      for (final r in accepted) {
        final iSent = r['fromId'] == uid;
        friends.add(await _loadProfile(
          (iSent ? r['toId'] : r['fromId']) as String,
          fallbackName: (iSent ? r['toName'] : r['fromName']) as String?,
          fallbackPhoto: (iSent ? r['toPhoto'] : r['fromPhoto']) as String?,
        ));
      }
      friends.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return friends;
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat teman: $e');
      return [];
    }
  }

  /// Kirim permintaan pertemanan. Bila orang itu sudah lebih dulu mengirim
  /// permintaan ke kita, permintaannya langsung diterima.
  Future<void> addFriend(UserProfileModel user) async {
    final uid = _requireUid();
    if (user.userId == uid) return;
    final requests = await _myFriendRequests();
    final incoming = requests.where((r) => r['fromId'] == user.userId && r['toId'] == uid);
    if (incoming.isNotEmpty) {
      if (incoming.first['status'] != 'accepted') await acceptFriendRequest(user);
      return;
    }
    if (requests.any((r) => r['fromId'] == uid && r['toId'] == user.userId)) return;

    final me = currentUserProfile;
    await _friendRequests.doc('${uid}_${user.userId}').set({
      'fromId': uid,
      'fromName': me.displayName,
      'fromPhoto': me.photoUrl,
      'toId': user.userId,
      'toName': user.displayName,
      'toPhoto': user.photoUrl,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _notify(
      receiverId: user.userId,
      type: NotificationType.friendRequest,
      referenceId: uid,
      message: '${me.displayName} ingin berteman denganmu.',
    );
  }

  /// Pengguna lain yang belum berteman / belum ada permintaan dengan kita.
  Future<List<UserProfileModel>> getRecommendedFriends() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return [];
    try {
      final related = (await _myFriendRequests())
          .expand((r) => [r['fromId'] as String?, r['toId'] as String?])
          .whereType<String>()
          .toSet();
      final snap = await _publicProfiles.orderBy('updatedAt', descending: true).limit(40).get();
      return snap.docs
          .where((d) => d.id != uid && !related.contains(d.id))
          .map((d) => _profileFrom(d.id, d.data()))
          .take(20)
          .toList();
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat rekomendasi teman: $e');
      return [];
    }
  }

  /// Cari pengguna berdasarkan awalan nama (tidak peka huruf besar/kecil).
  Future<List<UserProfileModel>> searchUsers(String query) async {
    final uid = _uid;
    final q = query.toLowerCase().trim();
    if (uid == null || !_cloudReady || q.isEmpty) return [];
    try {
      final snap = await _publicProfiles
          .orderBy('searchName')
          .startAt([q])
          .endAt(['$q\uf8ff'])
          .limit(20)
          .get();
      return snap.docs
          .where((d) => d.id != uid)
          .map((d) => _profileFrom(d.id, d.data()))
          .toList();
    } catch (e) {
      debugPrint('[CommunityService] Gagal mencari pengguna: $e');
      return [];
    }
  }

  Future<List<UserProfileModel>> getFriendRequests() async {
    final uid = _uid;
    if (uid == null) return [];
    try {
      final pending = (await _myFriendRequests())
          .where((r) => r['toId'] == uid && r['status'] == 'pending');
      return [
        for (final r in pending)
          await _loadProfile(
            r['fromId'] as String,
            fallbackName: r['fromName'] as String?,
            fallbackPhoto: r['fromPhoto'] as String?,
          ),
      ];
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat permintaan pertemanan: $e');
      return [];
    }
  }

  Future<void> acceptFriendRequest(UserProfileModel user) async {
    final uid = _requireUid();
    await _friendRequests.doc('${user.userId}_$uid').update({
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
    });
    await _notify(
      receiverId: user.userId,
      type: NotificationType.friendAccepted,
      referenceId: uid,
      message: '${currentUserProfile.displayName} menerima permintaan pertemananmu.',
    );
  }

  Future<void> rejectFriendRequest(String userId) async {
    final uid = _requireUid();
    await _friendRequests.doc('${userId}_$uid').delete();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 2. DATA KOMUNITAS (COMMUNITIES)
  // ─────────────────────────────────────────────────────────────────────────────
  /// Semua komunitas publik, ditambah komunitas privat yang diikuti pengguna.
  Future<List<CommunityModel>> getAllCommunities() async {
    if (!_cloudReady || _uid == null) return [];
    final uid = _uid!;
    try {
      final snap = await _communities.orderBy('createdAt', descending: true).limit(200).get();
      return snap.docs
          .map((d) => CommunityModel.fromJson({...d.data(), 'communityId': d.id}))
          .where((c) => !c.isPrivate || c.memberIds.contains(uid))
          .toList();
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat komunitas: $e');
      return [];
    }
  }

  Future<List<CommunityModel>> getJoinedCommunities() async {
    final uid = _uid;
    if (uid == null) return [];
    final all = await getAllCommunities();
    return all.where((c) => c.memberIds.contains(uid)).toList();
  }

  Future<void> joinCommunity(String communityId) => _setMembership(communityId, join: true);

  Future<void> leaveCommunity(String communityId) => _setMembership(communityId, join: false);

  /// Ubah keanggotaan dalam transaksi, agar jumlah anggota selalu sama dengan
  /// daftar anggota walau banyak orang bergabung bersamaan.
  Future<void> _setMembership(String communityId, {required bool join}) async {
    final uid = _requireUid();
    final ref = _communities.doc(communityId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final members = List<String>.from(
        (snap.data()?['memberIds'] as List<dynamic>? ?? const []).map((e) => e.toString()),
      );
      final isMember = members.contains(uid);
      if (join == isMember) return;
      if (join) {
        members.add(uid);
      } else {
        members.remove(uid);
      }
      tx.update(ref, {'memberIds': members, 'memberCount': members.length});
    });

    if (join) {
      final snap = await ref.get();
      final adminId = snap.data()?['adminId'] as String?;
      if (adminId != null && adminId != uid) {
        await _notify(
          receiverId: adminId,
          type: NotificationType.communityJoined,
          referenceId: communityId,
          message: '${currentUserProfile.displayName} bergabung ke "${snap.data()?['name'] ?? 'komunitas'}".',
        );
      }
    }
  }

  Future<void> createCommunity(CommunityModel community) async {
    final uid = _requireUid();
    final ref = community.communityId.isNotEmpty
        ? _communities.doc(community.communityId)
        : _communities.doc();
    final data = community.toJson()
      ..['communityId'] = ref.id
      ..['adminId'] = uid
      ..['memberIds'] = [uid]
      ..['memberCount'] = 1
      ..['createdAt'] = Timestamp.fromDate(community.createdAt);
    await ref.set(data);

    // Tambah notifikasi
    await addNotification(CommunityNotificationModel(
      notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      receiverId: uid,
      type: NotificationType.communityJoined,
      senderId: uid,
      senderName: currentUserProfile.displayName,
      referenceId: ref.id,
      message: 'Komunitas "${community.name}" berhasil dibuat!',
    ));
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 3. POSTINGAN & DISKUSI KOMUNITAS
  // ─────────────────────────────────────────────────────────────────────────────
  Future<List<CommunityPostModel>> getPostsForCommunity(String communityId) async {
    if (!_cloudReady || _uid == null) return [];
    try {
      // Tanpa orderBy di query agar tidak perlu composite index; urutkan di sini.
      final snap = await _posts.where('communityId', isEqualTo: communityId).get();
      return snap.docs
          .map((d) => CommunityPostModel.fromJson({...d.data(), 'postId': d.id}))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat postingan: $e');
      return [];
    }
  }

  Future<void> addPost(CommunityPostModel post) async {
    final uid = _requireUid();
    final ref = post.postId.isNotEmpty ? _posts.doc(post.postId) : _posts.doc();
    final data = post.toJson()
      ..['postId'] = ref.id
      ..['userId'] = uid
      ..['likes'] = <String>[]
      ..['commentCount'] = 0
      ..['createdAt'] = Timestamp.fromDate(post.createdAt);
    await ref.set(data);
  }

  Future<void> toggleLikePost(String postId) async {
    final uid = _requireUid();
    final ref = _posts.doc(postId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final likes = (snap.data()?['likes'] as List<dynamic>? ?? const []).map((e) => e.toString());
      tx.update(ref, {
        'likes': likes.contains(uid)
            ? FieldValue.arrayRemove([uid])
            : FieldValue.arrayUnion([uid]),
      });
    });
  }

  Future<List<CommunityCommentModel>> getCommentsForPost(String postId) async {
    if (!_cloudReady || _uid == null) return [];
    try {
      final snap = await _comments.where('postId', isEqualTo: postId).get();
      return snap.docs
          .map((d) => CommunityCommentModel.fromJson({...d.data(), 'commentId': d.id}))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat komentar: $e');
      return [];
    }
  }

  /// Simpan komentar dan naikkan jumlah komentar postingan dalam satu batch.
  Future<void> addComment(CommunityCommentModel comment) async {
    final uid = _requireUid();
    final ref = comment.commentId.isNotEmpty
        ? _comments.doc(comment.commentId)
        : _comments.doc();
    final data = comment.toJson()
      ..['commentId'] = ref.id
      ..['userId'] = uid
      ..['createdAt'] = Timestamp.fromDate(comment.createdAt);
    final batch = _db.batch()
      ..set(ref, data)
      ..update(_posts.doc(comment.postId), {'commentCount': FieldValue.increment(1)});
    await batch.commit();

    final post = await _posts.doc(comment.postId).get();
    final authorId = post.data()?['userId'] as String?;
    if (authorId != null && authorId != uid) {
      await _notify(
        receiverId: authorId,
        type: NotificationType.postComment,
        referenceId: comment.postId,
        message: '${currentUserProfile.displayName} mengomentari postinganmu.',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 4. CHAT DENGAN TEMAN (MESSAGES)
  // ─────────────────────────────────────────────────────────────────────────────
  String getChatId(String otherUserId) {
    final myId = _uid ?? currentUserProfile.userId;
    final ids = [myId, otherUserId]..sort();
    return 'chat_${ids[0]}_${ids[1]}';
  }

  CollectionReference<Map<String, dynamic>> _messagesOf(String chatId) =>
      _chats.doc(chatId).collection('messages');

  ChatMessageModel _messageFrom(String chatId, QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      ChatMessageModel.fromJson({...d.data(), 'messageId': d.id, 'chatId': chatId});

  Future<List<ChatMessageModel>> getMessages(String chatId) async {
    if (!_cloudReady || _uid == null) return [];
    try {
      final snap = await _messagesOf(chatId).orderBy('createdAt').limit(500).get();
      return snap.docs.map((d) => _messageFrom(chatId, d)).toList();
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat pesan: $e');
      return [];
    }
  }

  /// Pesan chat secara realtime, urut dari yang terlama.
  Stream<List<ChatMessageModel>> watchMessages(String chatId) {
    if (!_cloudReady || _uid == null) return Stream.value(const []);
    return _messagesOf(chatId)
        .orderBy('createdAt')
        .limit(500)
        .snapshots()
        .map((snap) => snap.docs.map((d) => _messageFrom(chatId, d)).toList());
  }

  Future<void> sendMessage({
    required String otherUserId,
    required String text,
    String imageUrl = '',
  }) async {
    final uid = _requireUid();
    final chatId = getChatId(otherUserId);
    final me = currentUserProfile;
    final now = DateTime.now();
    final msgRef = _messagesOf(chatId).doc();
    final batch = _db.batch()
      ..set(_chats.doc(chatId), {
        'chatId': chatId,
        'members': ([uid, otherUserId]..sort()),
        'lastMessage': text.isNotEmpty ? text : '📷 Gambar',
        'lastSenderId': uid,
        'updatedAt': Timestamp.fromDate(now),
      }, SetOptions(merge: true))
      ..set(msgRef, {
        'messageId': msgRef.id,
        'chatId': chatId,
        'senderId': uid,
        'senderName': me.displayName,
        'senderPhoto': me.photoUrl,
        'text': text,
        'imageUrl': imageUrl,
        'isRead': false,
        'createdAt': Timestamp.fromDate(now),
      });
    await batch.commit();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 5. NOTIFIKASI
  // ─────────────────────────────────────────────────────────────────────────────
  Future<List<CommunityNotificationModel>> getNotifications() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return [];
    try {
      final snap = await _notifications.where('receiverId', isEqualTo: uid).limit(100).get();
      return snap.docs
          .map((d) => CommunityNotificationModel.fromJson({...d.data(), 'notificationId': d.id}))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat notifikasi: $e');
      return [];
    }
  }

  Future<void> addNotification(CommunityNotificationModel notif) async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return;
    final ref = _notifications.doc();
    final data = notif.toJson()
      ..['notificationId'] = ref.id
      ..['senderId'] = uid
      ..['isRead'] = false
      ..['createdAt'] = Timestamp.fromDate(notif.createdAt);
    try {
      await ref.set(data);
    } catch (e) {
      // Notifikasi pelengkap: gagal kirim tidak membatalkan aksi utamanya.
      debugPrint('[CommunityService] Gagal mengirim notifikasi: $e');
    }
  }

  Future<void> _notify({
    required String receiverId,
    required NotificationType type,
    required String referenceId,
    required String message,
  }) {
    final me = currentUserProfile;
    return addNotification(CommunityNotificationModel(
      notificationId: '',
      receiverId: receiverId,
      type: type,
      senderId: _uid ?? me.userId,
      senderName: me.displayName,
      senderPhoto: me.photoUrl,
      referenceId: referenceId,
      message: message,
    ));
  }

  Future<void> markAllNotificationsRead() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return;
    final unread = await _notifications
        .where('receiverId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'isRead': true});
    }
    await batch.commit();
  }

}
