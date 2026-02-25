import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../auth/services/auth_service.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  int _selectedTabIndex = 0;
  final AuthService _authService = AuthService();
  
  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    final user = _authService.currentUser;
    if (user != null) {
      setState(() {
        _nameController.text = user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? '';
        _emailController.text = user.email ?? '';
        // TODO: Fetch phone and address from Supabase profiles table
        _phoneController.text = '(603) 555-0123'; // Placeholder
        _addressController.text = '3517 W. Gray St. Utica, Pennsylvania 57867'; // Placeholder
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('My Profile', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          // Custom Tab Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  _buildTabItem(index: 0, title: 'Personal'),
                  _buildTabItem(index: 1, title: 'Professional'),
                  _buildTabItem(index: 2, title: 'Documents'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          
          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildTabContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({required int index, required String title}) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent, 
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF64748B),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildPersonalTab();
      case 1:
        return const Center(child: Text('Professional Details Coming Soon'));
      case 2:
        return const Center(child: Text('Documents Coming Soon'));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(label: 'Full Name', controller: _nameController),
        const SizedBox(height: 16),
        _buildTextField(label: 'Email Address', controller: _emailController),
        const SizedBox(height: 16),
        _buildTextField(label: 'Phone Number', controller: _phoneController),
        const SizedBox(height: 16),
        _buildTextField(label: 'Address', controller: _addressController),
        const SizedBox(height: 40),
            
        // Optional: Save Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
               // Future: Save changes
            }, 
            child: const Text('Save Changes')
          )
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildTextField({required String label, required TextEditingController controller}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
             labelText: label,
             // Theme.of(context).inputDecorationTheme will apply defaults
             // which are OutlineInputBorder + filled
          ),
        ),
      ],
    );
  }
}
