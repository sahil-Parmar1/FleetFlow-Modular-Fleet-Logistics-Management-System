import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';

void main()
{
  runApp(MaterialApp(
    home: RegisterScreen(),
  ));
}
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  List<dynamic> roles = [];
  int? selectedRoleId;

  bool loadingRoles = true;
  bool registering = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    try {
      final data = await AuthApi.fetchRoles();
      setState(() {
        roles = data;
        selectedRoleId = roles.isNotEmpty ? roles[0]['id'] : null;
        loadingRoles = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        loadingRoles = false;
      });
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() || selectedRoleId == null) return;

    setState(() {
      registering = true;
      error = null;
    });

    try {
      final res = await AuthApi.register(
        fullName: fullNameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        roleId: selectedRoleId!,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Welcome ${res['user']['fullName']} 🎉")),
      );

      Navigator.pop(context); // back to login
    } catch (e) {
      setState(() {
        error = e.toString().replaceFirst("Exception: ", "");
      });
    } finally {
      setState(() => registering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: loadingRoles
            ? const Center(child: CircularProgressIndicator())
            : Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: fullNameController,
                decoration: const InputDecoration(labelText: "Full Name"),
                validator: (v) => v!.isEmpty ? "Enter full name" : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
                validator: (v) => v!.isEmpty ? "Enter email" : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: passwordController,
                decoration: const InputDecoration(labelText: "Password"),
                obscureText: true,
                validator: (v) =>
                v!.length < 6 ? "Minimum 6 characters" : null,
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<int>(
                value: selectedRoleId,
                items: roles
                    .map((role) => DropdownMenuItem<int>(
                  value: role['id'],
                  child: Text(role['name']),
                ))
                    .toList(),
                onChanged: (value) =>
                    setState(() => selectedRoleId = value),
                decoration:
                const InputDecoration(labelText: "Select Role"),
              ),

              const SizedBox(height: 20),

              if (error != null)
                Text(error!, style: const TextStyle(color: Colors.red)),

              ElevatedButton(
                onPressed: registering ? null : _register,
                child: registering
                    ? const CircularProgressIndicator()
                    : const Text("Register"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class AuthApi {
  // Android Emulator → 10.0.2.2
  // Real device → use your PC IP
  static const String baseUrl = "http://localhost:4000/api/auth";

  // Fetch roles
  static Future<List<dynamic>> fetchRoles() async {
    final res = await http.get(Uri.parse("$baseUrl/roles"));
    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Failed to load roles");
    }
  }

  // Register user
  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required int roleId,
  }) async {
    final res = await http.post(
      Uri.parse("$baseUrl/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "full_name": fullName,
        "email": email,
        "password": password,
        "role_id": roleId,
      }),
    );

    final data = jsonDecode(res.body);

    if (res.statusCode == 201) {
      return data; // contains token + user
    } else {
      throw Exception(data["error"] ?? "Registration failed");
    }
  }
}