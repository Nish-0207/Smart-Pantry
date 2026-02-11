import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/pantry_item.dart';
import 'auth_service.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AuthService _auth = AuthService();

  String? get _uid => _auth.currentUserId;

  DocumentReference get _userDoc {
    if (_uid == null) throw Exception("User not logged in");
    return _db.collection('users').doc(_uid);
  }

  // --- USER PROFILE (NICKNAMES) ---

  // Check if user has set a nickname
  Future<bool> hasNickname() async {
    final snap = await _userDoc.get();
    if (!snap.exists) return false;
    final data = snap.data() as Map<String, dynamic>;
    return data.containsKey('nickname') && data['nickname'] != null && data['nickname'].toString().isNotEmpty;
  }

  // Set Nickname and Photo
  Future<void> updateUserProfile(String nickname) async {
    await _userDoc.set({
      'nickname': nickname,
      'email': _auth.currentUserEmail,
      'photoUrl': _auth.currentUserPhotoUrl,
    }, SetOptions(merge: true));
  }

  // --- FAMILY MANAGEMENT ---

  Stream<DocumentSnapshot> getUserProfile() {
    return _userDoc.snapshots();
  }

  Future<void> createFamily() async {
    if (_uid == null) return;
    String familyCode = const Uuid().v4().substring(0, 6).toUpperCase();
    
    DocumentReference familyRef = _db.collection('families').doc();
    
    await familyRef.set({
      'code': familyCode,
      'adminId': _uid,
      'members': [_uid],
      'pendingRequests': [],
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _userDoc.set({'familyId': familyRef.id}, SetOptions(merge: true));
  }

  Future<String> requestToJoinFamily(String code) async {
    if (_uid == null) return "Error";
    final query = await _db.collection('families').where('code', isEqualTo: code).get();

    if (query.docs.isEmpty) return "Invalid Code";

    final familyDoc = query.docs.first;
    List members = familyDoc['members'] ?? [];
    List requests = familyDoc['pendingRequests'] ?? [];

    if (members.contains(_uid)) return "Already a member";
    if (requests.contains(_uid)) return "Request already sent";

    await familyDoc.reference.update({
      'pendingRequests': FieldValue.arrayUnion([_uid])
    });

    return "Success";
  }

  Future<void> acceptRequest(String familyId, String newMemberUid) async {
    await _db.collection('families').doc(familyId).update({
      'members': FieldValue.arrayUnion([newMemberUid]),
      'pendingRequests': FieldValue.arrayRemove([newMemberUid]),
    });
    await _db.collection('users').doc(newMemberUid).set({
      'familyId': familyId
    }, SetOptions(merge: true));
  }

  Future<void> rejectRequest(String familyId, String targetUid) async {
    await _db.collection('families').doc(familyId).update({
      'pendingRequests': FieldValue.arrayRemove([targetUid]),
    });
  }

  // Remove a member (Admin Only)
  Future<void> removeMember(String familyId, String targetUid) async {
    await _db.collection('families').doc(familyId).update({
      'members': FieldValue.arrayRemove([targetUid]),
    });
    // Unlink user
    await _db.collection('users').doc(targetUid).update({
      'familyId': FieldValue.delete(),
    });
  }

  // Leave Family (User)
  Future<void> leaveFamily(String familyId) async {
    await removeMember(familyId, _uid!);
  }

  // Delete Family (Admin Only) - Dissolves the group
  Future<void> deleteFamily(String familyId) async {
    final familyDoc = await _db.collection('families').doc(familyId).get();
    final members = List.from(familyDoc['members'] ?? []);

    // 1. Delete Family Doc
    await _db.collection('families').doc(familyId).delete();

    // 2. Remove familyId from all members
    for (var memberId in members) {
      await _db.collection('users').doc(memberId).update({
        'familyId': FieldValue.delete(),
      });
    }
  }

  Stream<DocumentSnapshot> getFamilyStream(String familyId) {
    return _db.collection('families').doc(familyId).snapshots();
  }

  // --- ITEM MANAGEMENT & HISTORY ---

  Future<CollectionReference> _getItemsCollection() async {
    final userSnap = await _userDoc.get();
    if (userSnap.exists) {
      final data = userSnap.data() as Map<String, dynamic>;
      if (data.containsKey('familyId') && data['familyId'] != null) {
        return _db.collection('families').doc(data['familyId']).collection('pantryItems');
      }
    }
    return _userDoc.collection('personalItems');
  }

  Future<CollectionReference> _getHistoryCollection() async {
    final userSnap = await _userDoc.get();
    if (userSnap.exists) {
      final data = userSnap.data() as Map<String, dynamic>;
      if (data.containsKey('familyId') && data['familyId'] != null) {
        return _db.collection('families').doc(data['familyId']).collection('history');
      }
    }
    return _userDoc.collection('history');
  }

  Stream<List<PantryItem>> getItems() async* {
    final col = await _getItemsCollection();
    yield* col.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return PantryItem.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> addItem(PantryItem item) async {
    final col = await _getItemsCollection();
    await col.doc(item.id).set(item.toMap());
  }

  Future<void> updateItem(PantryItem item) async {
    final col = await _getItemsCollection();
    await col.doc(item.id).update(item.toMap());
  }

  // Add Note
  Future<void> updateItemNote(String itemId, String note) async {
    final col = await _getItemsCollection();
    await col.doc(itemId).update({'note': note});
  }

  // ARCHIVE ITEM (Used/Deleted)
  Future<void> archiveItem(PantryItem item, String action) async {
    // 1. Get User Nickname for "Deleted By"
    final userSnap = await _userDoc.get();
    final userData = userSnap.data() as Map<String, dynamic>;
    final nickname = userData['nickname'] ?? 'Unknown';

    // 2. Create History Record
    final historyCol = await _getHistoryCollection();
    await historyCol.add({
      ...item.toMap(),
      'archivedAt': FieldValue.serverTimestamp(),
      'action': action, // "Deleted" or "Used"
      'actionBy': nickname,
      'actionByUid': _uid,
    });

    // 3. Delete from Pantry
    final itemCol = await _getItemsCollection();
    await itemCol.doc(item.id).delete();
  }

  // Get History Stream
  Stream<QuerySnapshot> getHistoryStream() async* {
    final col = await _getHistoryCollection();
    yield* col.orderBy('archivedAt', descending: true).snapshots();
  }
  
  // Get User Details (Nickname & Photo)
  Future<Map<String, Map<String, dynamic>>> getUserDetails(List<dynamic> uids) async {
    Map<String, Map<String, dynamic>> users = {};
    for (String uid in uids) {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        users[uid] = doc.data() as Map<String, dynamic>;
      }
    }
    return users;
  }
}