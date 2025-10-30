import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.email});
  final String email;
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  bool isCamera = true;
  String title = "Camera";

  File? topWearImage;
  File? bottomWearImage;
  File? footwearImage;

  bool _isLoading = false;

  final ImagePicker picker = ImagePicker();
  final FirebaseStorage storage = FirebaseStorage.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<void> _pickImage(String type) async {
    final XFile? pickedImage = await picker.pickImage(
      source: isCamera ? ImageSource.camera : ImageSource.gallery,
    );
    if (pickedImage != null) {
      setState(() {
        if (type == "top") topWearImage = File(pickedImage.path);
        if (type == "bottom") bottomWearImage = File(pickedImage.path);
        if (type == "foot") footwearImage = File(pickedImage.path);
      });
    }
  }

  Future<void> _submitImages() async {
    if (topWearImage == null ||
        bottomWearImage == null ||
        footwearImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select all three images.")),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      // Unique wardrobe ID
      String wardrobeId = const Uuid().v4();

      // Upload each image
      String topUrl = await _uploadToStorage(topWearImage!, "top_$wardrobeId");
      String bottomUrl = await _uploadToStorage(
        bottomWearImage!,
        "bottom_$wardrobeId",
      );
      String footUrl = await _uploadToStorage(
        footwearImage!,
        "foot_$wardrobeId",
      );

      // Save URLs in Firestore
      await firestore.collection("wardrobe").doc(wardrobeId).set({
        "wardrobeId": wardrobeId,
        "topimg": topUrl,
        "bottomimg": bottomUrl,
        "footimg": footUrl,
        "createdAt": FieldValue.serverTimestamp(),
        "createdBy": widget.email,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Images uploaded successfully!")),
      );

      // Reset
      setState(() {
        _isLoading = false;
        topWearImage = null;
        bottomWearImage = null;
        footwearImage = null;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Upload failed: $e")));
    }
  }

  Future<String> _uploadToStorage(File file, String filename) async {
    final ref = storage.ref().child("wardrobe_images/$filename.jpg");
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Widget _buildImageSection(String label, File? image, String type) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          Expanded(
            flex: 2,
            child:
                image != null
                    ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        image,
                        height: 60,
                        width: 60,
                        fit: BoxFit.cover,
                      ),
                    )
                    : const SizedBox(height: 60, width: 60),
          ),
          IconButton(
            onPressed: () => _pickImage(type),
            icon: Icon(
              isCamera
                  ? Icons.camera_alt_outlined
                  : Icons.photo_library_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 120),
            child: ListView(
              children: [
                const SizedBox(height: 60),
                Center(
                  child: Text(
                    'Upload using $title',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                _buildImageSection("Top Wear", topWearImage, "top"),
                _buildImageSection("Bottom Wear", bottomWearImage, "bottom"),
                _buildImageSection("Footwear", footwearImage, "foot"),

                const SizedBox(height: 20),
                Center(
                  child: ElevatedButton(
                    onPressed: _submitImages,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const CircularProgressIndicator(
                              color: Color.fromARGB(255, 88, 248, 60),
                            )
                            : const Text("Submit"),
                  ),
                ),
              ],
            ),
          ),

          // Floating bar
          Positioned(
            left: 16,
            right: 16,
            bottom: 40,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E1E1E), Color(0xFF2D2D2D)],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        title = "Camera";
                        isCamera = true;
                      });
                    },
                    child: Text(
                      'Camera',
                      style: TextStyle(
                        color: isCamera ? Colors.white : Colors.grey,
                        fontSize: 16,
                        fontWeight:
                            isCamera ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        title = "Gallery";
                        isCamera = false;
                      });
                    },
                    child: Text(
                      'Gallery',
                      style: TextStyle(
                        color: !isCamera ? Colors.white : Colors.grey,
                        fontSize: 16,
                        fontWeight:
                            !isCamera ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
