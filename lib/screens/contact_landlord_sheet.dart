import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/message_service.dart';

class ContactLandlordSheet extends StatefulWidget {
  final int landlordId;
  final int houseId;
  final String houseName;
  final String landlordName;
  
  const ContactLandlordSheet({
    super.key,
    required this.landlordId,
    required this.houseId,
    required this.houseName,
    required this.landlordName,
  });

  @override
  State<ContactLandlordSheet> createState() => _ContactLandlordSheetState();
}

class _ContactLandlordSheetState extends State<ContactLandlordSheet> {
  final MessageService _messageService = MessageService();
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;
  Map<String, dynamic>? _contactInfo;
  bool _isLoadingContact = true;
  
  @override
  void initState() {
    super.initState();
    _loadContactInfo();
  }
  
  Future<void> _loadContactInfo() async {
    final info = await _messageService.getUserContact(widget.landlordId);
    setState(() {
      _contactInfo = info;
      _isLoadingContact = false;
    });
  }
  
  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() {
      _isSending = true;
    });
    
    final success = await _messageService.sendMessage(
      receiverId: widget.landlordId,
      boardingHouseId: widget.houseId,
      message: message,
    );
    
    setState(() {
      _isSending = false;
    });
    
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Message sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      _messageController.clear();
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send message. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _makePhoneCall(String phoneNumber) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not make phone call')),
      );
    }
  }
  
  void _sendEmail(String email) async {
    final Uri emailUri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open email app')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Contact Landlord',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            widget.houseName,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),
          
          // Contact Info Section
          if (_isLoadingContact)
            const Center(child: CircularProgressIndicator())
          else if (_contactInfo != null && (_contactInfo!['phone_number'] != null || _contactInfo!['contact_email'] != null))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Contact Information',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (_contactInfo!['phone_number'] != null)
                  ListTile(
                    leading: const Icon(Icons.phone, color: Colors.green),
                    title: const Text('Call'),
                    subtitle: Text(_contactInfo!['phone_number']),
                    onTap: () => _makePhoneCall(_contactInfo!['phone_number']),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: Colors.grey[50],
                  ),
                if (_contactInfo!['contact_email'] != null)
                  ListTile(
                    leading: const Icon(Icons.email, color: Colors.blue),
                    title: const Text('Email'),
                    subtitle: Text(_contactInfo!['contact_email']),
                    onTap: () => _sendEmail(_contactInfo!['contact_email']),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: Colors.grey[50],
                  ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
              ],
            ),
          
          // Message Section
          const Text(
            'Send a Message',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _messageController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Ask about availability, price, etc...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSending ? null : _sendMessage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSending
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Send Message',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}