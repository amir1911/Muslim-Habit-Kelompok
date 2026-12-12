import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:muslim_habit/models/community/community_model.dart';
import 'package:muslim_habit/models/community/community_post_model.dart';
import 'package:muslim_habit/services/community_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeFirebaseFirestore db;
  late CommunityService ani;
  late CommunityService budi;

  CommunityModel newCommunity({bool isPrivate = false}) => CommunityModel(
        communityId: 'comm_test',
        name: 'Kajian Subuh',
        description: 'Belajar bersama setelah Subuh',
        category: 'Kajian',
        isPrivate: isPrivate,
        rules: 'Saling menghormati',
        adminId: 'siapa_saja',
        memberCount: 99,
        memberIds: const ['palsu'],
        createdAt: DateTime(2026, 12, 1),
      );

  CommunityPostModel newPost(String id) => CommunityPostModel(
        postId: id,
        communityId: 'comm_test',
        userId: 'siapa_saja',
        userName: 'Ani',
        userPhoto: '',
        content: 'Assalamualaikum',
        likes: const ['palsu'],
        commentCount: 7,
        createdAt: DateTime(2026, 12, 2),
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      // Data contoh lama di perangkat harus dibuang.
      'community_list_v1': '[{"communityId":"comm_01","name":"Dummy"}]',
    });
    db = FakeFirebaseFirestore();
    ani = CommunityService(firestore: db, currentUid: () => 'uid_ani');
    budi = CommunityService(firestore: db, currentUid: () => 'uid_budi');
    await ani.init();
  });

  test('Tanpa data contoh: daftar komunitas awalnya kosong', () async {
    expect(await ani.getAllCommunities(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('community_list_v1'), isNull);
  });

  test('Komunitas yang dibuat Ani terlihat oleh Budi, dengan Ani sebagai admin', () async {
    await ani.createCommunity(newCommunity());

    final seenByBudi = await budi.getAllCommunities();
    expect(seenByBudi, hasLength(1));
    expect(seenByBudi.first.adminId, 'uid_ani');
    expect(seenByBudi.first.memberIds, ['uid_ani']);
    expect(seenByBudi.first.memberCount, 1);
  });

  test('Bergabung dan keluar menjaga jumlah anggota tetap cocok', () async {
    await ani.createCommunity(newCommunity());

    await budi.joinCommunity('comm_test');
    await budi.joinCommunity('comm_test'); // dua kali tidak menghitung dobel
    var comm = (await budi.getAllCommunities()).first;
    expect(comm.memberIds, ['uid_ani', 'uid_budi']);
    expect(comm.memberCount, 2);
    expect(await budi.getJoinedCommunities(), hasLength(1));

    await budi.leaveCommunity('comm_test');
    comm = (await budi.getAllCommunities()).first;
    expect(comm.memberIds, ['uid_ani']);
    expect(comm.memberCount, 1);
  });

  test('Komunitas privat hanya terlihat oleh anggotanya', () async {
    await ani.createCommunity(newCommunity(isPrivate: true));
    expect(await ani.getAllCommunities(), hasLength(1));
    expect(await budi.getAllCommunities(), isEmpty);
  });

  test('Postingan, like, dan komentar tersimpan bersama untuk semua pengguna', () async {
    await ani.createCommunity(newCommunity());
    await ani.addPost(newPost('post_1'));

    var posts = await budi.getPostsForCommunity('comm_test');
    expect(posts, hasLength(1));
    expect(posts.first.userId, 'uid_ani');
    expect(posts.first.likes, isEmpty);
    expect(posts.first.commentCount, 0);

    await budi.toggleLikePost('post_1');
    await ani.toggleLikePost('post_1');
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.likes, containsAll(['uid_ani', 'uid_budi']));

    await budi.toggleLikePost('post_1'); // batal suka
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.likes, ['uid_ani']);

    await budi.addComment(CommunityCommentModel(
      commentId: 'c1',
      postId: 'post_1',
      userId: 'siapa_saja',
      userName: 'Budi',
      userPhoto: '',
      content: 'Waalaikumsalam',
      createdAt: DateTime(2026, 12, 3),
    ));
    final comments = await ani.getCommentsForPost('post_1');
    expect(comments, hasLength(1));
    expect(comments.first.userId, 'uid_budi');
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.commentCount, 1);
  });

  test('Belum masuk akun: menulis ditolak dengan pesan yang jelas', () async {
    final guest = CommunityService(firestore: db, currentUid: () => null);
    expect(await guest.getAllCommunities(), isEmpty);
    expect(() => guest.createCommunity(newCommunity()), throwsStateError);
  });

  test('Daftar anggota memakai profil publik, admin di urutan pertama', () async {
    await budi.init();
    await ani.createCommunity(newCommunity());
    await budi.joinCommunity('comm_test');
    await db.collection('public_profiles').doc('uid_ani').set({'displayName': 'Ani'});
    await db.collection('public_profiles').doc('uid_budi').set({'displayName': 'Budi'});

    final comm = (await budi.getAllCommunities()).first;
    final members = await budi.getCommunityMembers(comm);
    expect(members.map((m) => m.displayName), ['Ani', 'Budi']);
  });
}
