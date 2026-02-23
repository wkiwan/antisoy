import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const AntiSoyApp());
}

class AntiSoyApp extends StatelessWidget {
  const AntiSoyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "AntiSoy",
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'Roboto',
      ),

      home: const HomeScreen(),
    );
  }
}

////////////////////////////////////////////////////////////
/// HISTORY STORAGE
////////////////////////////////////////////////////////////

List<Map<String, dynamic>> scanHistory = [];

////////////////////////////////////////////////////////////
/// HOME SCREEN
////////////////////////////////////////////////////////////

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: const Text("AntiSoy"),
        centerTitle: true,

        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HistoryScreen(),
                ),
              );
            },
          )
        ],
      ),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              const Icon(
                Icons.health_and_safety,
                size: 100,
                color: Colors.green,
              ),

              const SizedBox(height: 20),

              const Text(
                "Welcome to AntiSoy",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                "AntiSoy helps you instantly check if a food product contains soy.\n\nSimply scan the barcode and AntiSoy will tell you if it is safe or not.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 40),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),

                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ScannerScreen(),
                    ),
                  );
                },

                child: const Text(
                  "Start Scanning",
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// SCANNER SCREEN
////////////////////////////////////////////////////////////

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool isScanning = true;

  Future<void> fetchProduct(String barcode) async {
    final url =
        "https://world.openfoodfacts.org/api/v0/product/$barcode.json";

    final response = await http
    .get(Uri.parse(url))
    .timeout(const Duration(seconds: 8));

    final data = jsonDecode(response.body);

    if (data["status"] == 0) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Product not found, please try again"),
        ),
      );

      setState(() {
        isScanning = true;
      });

      return;
    }

    final product = data["product"];

    final ingredients =
        (product["ingredients_text"] ?? "").toString().toLowerCase();

    final name = product["product_name"] ?? "Unknown product";

    final containsSoy = ingredients.contains("soy");

    final safe = !containsSoy;

    scanHistory.add({
      "name": name,
      "safe": safe,
      "time": DateTime.now().toString()
    });

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(safe: safe),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Product"),
      ),

      body: Stack(
        children: [

          MobileScanner(
            onDetect: (BarcodeCapture capture) {
              if (!isScanning) return;

              final barcode = capture.barcodes.first;

              final String? code = barcode.rawValue;

              if (code != null) {
                setState(() {
                  isScanning = false;
                });

                fetchProduct(code);
              }
            },
          ),

          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 4),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// RESULT SCREEN
////////////////////////////////////////////////////////////

class ResultScreen extends StatefulWidget {
  final bool safe;

  const ResultScreen({super.key, required this.safe});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    controller.repeat(reverse: true);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = widget.safe;

    return Scaffold(
      backgroundColor: safe ? Colors.green : Colors.red,

      body: Center(
        child: ScaleTransition(
          scale: Tween(begin: 0.8, end: 1.2).animate(controller),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              Icon(
                safe ? Icons.check_circle : Icons.warning,
                size: 150,
                color: Colors.white,
              ),

              const SizedBox(height: 20),

              Text(
                safe ? "SAFE" : "CONTAINS SOY",
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////////
/// HISTORY SCREEN
////////////////////////////////////////////////////////////

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan History"),

        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              scanHistory.clear();

              Navigator.pop(context);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HistoryScreen(),
                ),
              );
            },
          )
        ],
      ),

      body: scanHistory.isEmpty
          ? const Center(
              child: Text("No scans yet"),
            )
          : ListView.builder(
              itemCount: scanHistory.length,

              itemBuilder: (context, index) {
                final item = scanHistory[index];

                return ListTile(
                  leading: Icon(
                    item["safe"]
                        ? Icons.check_circle
                        : Icons.warning,
                    color:
                        item["safe"] ? Colors.green : Colors.red,
                  ),

                  title: Text(item["name"]),

                  subtitle: Text(item["time"]),
                );
              },
            ),
    );
  }
}
