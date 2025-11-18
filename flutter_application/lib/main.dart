import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// IMPLEMENTATION OF TASK 1:
// 1. Initialize Firebase in main()
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // IMPLEMENTATION OF TASK 9 & 10: FCM Token & Foreground Handling Setup
  await setupFCM();
  
  runApp(const MyApp());
}

final FirebaseFirestore _firestore = FirebaseFirestore.instance;

final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> setupFCM() async {
  final messaging = FirebaseMessaging.instance;

  // 1. Request notification permission (Task 9)
  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    announcement: false,
    badge: true,
    carPlay: false,
    criticalAlert: false,
    provisional: false,
    sound: true,
  );
  print('Permission status: ${settings.authorizationStatus}');

  // 2. Print FCM token to console using getToken() (Task 9)
  String? token = await messaging.getToken();
  print('FCM Token: $token');

  // Initialize local notifications for Task 10
  const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
  await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // 3. Listen to FirebaseMessaging.onMessage (Foreground Push Notification Handling) (Task 10)
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print('Got a message whilst in the foreground!');
    print('Message data: ${message.data}');

    if (message.notification != null) {
      print('Message also contained a notification: ${message.notification!.body}');

      // 4. Show notification using flutter_local_notifications (Task 10)
      _flutterLocalNotificationsPlugin.show(
        message.hashCode, // Unique ID for notification
        message.notification!.title,
        message.notification!.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel', // ID
            'High Importance Notifications', // Name
            channelDescription: 'This channel is used for important notifications.',
            importance: Importance.max,
          ),
        ),
      );
    }
  });
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Firebase Assignment',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MessageScreen(),
    );
  }
}

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  final TextEditingController _messageController = TextEditingController();

  // Function to add a document (Task 3)
  void _addMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    // 1. Add document with text + Timestamp.now()
    await _firestore.collection('messages').add({
      'text': _messageController.text.trim(),
      'createdAt': Timestamp.now(),
    });

    _messageController.clear();
    // 2. Verification is manual: Check Firebase console for new document (Task 3)
  }

  // Function to show the update dialog (Task 5)
  void _showUpdateDialog(String docId, String currentText) {
    final TextEditingController updateController = TextEditingController(text: currentText);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Message'),
          content: TextField(
            controller: updateController,
            decoration: const InputDecoration(hintText: 'New message text'),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Save'),
              onPressed: () {
                if (updateController.text.trim().isNotEmpty) {
                  // 3. Use .update() to save changes (Task 5)
                  _firestore.collection('messages').doc(docId).update({
                    'text': updateController.text.trim(),
                    // Optionally update a 'updatedAt' field here
                  });
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
  
  // Function to delete a document (Task 6)
  void _deleteMessage(String docId) async {
    // 2. Call .delete() on the document
    await _firestore.collection('messages').doc(docId).delete();
    // 3. Confirmation is automatic: Item disappears from UI and Firestore (Task 6)
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firestore Chat Assignment')),
      body: Column(
        children: <Widget>[
          Expanded(
            // IMPLEMENTATION OF TASK 4:
            child: 
            // 1. Use StreamBuilder with .snapshots()
            StreamBuilder<QuerySnapshot>(
              // 2. Connect to the 'messages' collection and order by time
              stream: _firestore
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No messages yet.'));
                }

                // Display message list dynamically
                final messages = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true, // Display latest at the bottom
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final messageDoc = messages[index];
                    final messageText = messageDoc['text'] as String;
                    final messageId = messageDoc.id;

                    return ListTile(
                      title: Text(messageText),
                      subtitle: Text(
                        (messageDoc['createdAt'] as Timestamp).toDate().toString(),
                        style: const TextStyle(fontSize: 10),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // IMPLEMENTATION OF TASK 5:
                          // 1. Add an Edit button
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showUpdateDialog(messageId, messageText),
                          ),
                          // IMPLEMENTATION OF TASK 6:
                          // 1. Add Delete button
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteMessage(messageId),
                          ),
                        ],
                      ),
                    );
                  },
                );
                // 3. Confirmation: List updates instantly on new documents (Task 4)
              },
            ),
          ),
          
          // IMPLEMENTATION OF TASK 3:
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: <Widget>[
                // 1. Create a TextField
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      labelText: 'Enter Message',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // 1. Create submit button
                ElevatedButton(
                  onPressed: _addMessage,
                  child: const Text('Send'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// IMPLEMENTATION OF TASK 7

// const functions = require("firebase-functions"); 
// exports.helloHttp = functions.https.onRequest((request, response) => {
//   response.json({ message: "Hello from a Firebase HTTP Function!" });
// });

//IMPLEMENTATION OF TASK 8:

// const functions = require("firebase-functions");
// exports.onMessageCreate = functions.firestore
//     .document("messages/{docId}") // 1. Create trigger for /messages/{docId}
//     .onCreate((snap, context) => {
//       const newMessage = snap.data();
//       // 2. Log new message content
//       console.log("New message added:", newMessage.text);
//       return null; // Must return a Promise, or null/undefined if nothing async
//     });