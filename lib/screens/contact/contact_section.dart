import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/animated_hover_button.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/portfolio_media.dart';
import '../../widgets/section_heading.dart';

class ContactSection extends StatefulWidget {
  const ContactSection({
    super.key,
    required this.details,
    required this.section,
    required this.live,
    required this.preview,
  });
  final Json details;
  final Json section;
  final bool live;
  final bool preview;

  @override
  State<ContactSection> createState() => _ContactSectionState();
}

class _ContactSectionState extends State<ContactSection> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_form.currentState!.validate()) return;
    if (widget.preview) {
      setState(
        () => _notice = 'This is a preview. Your enquiry was not submitted.',
      );
      return;
    }
    if (!widget.live) {
      final to = widget.details.text('email');
      if (to.isNotEmpty) {
        final link =
            'mailto:$to?subject=${Uri.encodeComponent('Portfolio enquiry from ${_name.text}')}&body=${Uri.encodeComponent('${_message.text}\n\n${_email.text}')}';
        await openPortfolioLink(context, link);
      }
      return;
    }
    setState(() {
      _sending = true;
      _notice = null;
    });
    try {
      await PortfolioContent.enquire({
        'name': _name.text,
        'email': _email.text,
        'message': _message.text,
      });
      if (!mounted) return;
      for (final controller in [_name, _email, _message]) {
        controller.clear();
      }
      setState(() => _notice = 'Message sent.');
    } catch (error) {
      if (mounted) {
        setState(
          () => _notice = error is StateError
              ? error.message
              : 'Message could not be sent. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final email = widget.details.text('email');
    final phone = widget.details.text('phone');
    final location = widget.details.text('location');
    final contactLabel = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SectionPresentation.width(context, 800),
        ),
        child: Column(
          children: [
            SectionHeading(
              title: widget.section.text('title'),
              description: widget.section.text('description'),
              centered: true,
            ),
            if (widget.details['form'] == true &&
                (widget.live || widget.preview || email.isNotEmpty)) ...[
              const SizedBox(height: 56),
              GlassContainer(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    children: [
                      _field('Name', Icons.person_outline, _name, 100),
                      const SizedBox(height: 12),
                      _field(
                        'Email',
                        Icons.email_outlined,
                        _email,
                        254,
                        email: true,
                      ),
                      const SizedBox(height: 12),
                      _field(
                        'Message',
                        Icons.message_outlined,
                        _message,
                        4000,
                        lines: 5,
                      ),
                      const SizedBox(height: 24),
                      if (_sending)
                        const CircularProgressIndicator(
                          semanticsLabel: 'Sending message',
                        )
                      else
                        AnimatedHoverButton(
                          text: 'Send Message',
                          icon: Icons.send,
                          onPressed: _submit,
                        ),
                      if (_notice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(_notice!, textAlign: TextAlign.center),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                if (email.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => openPortfolioLink(
                      context,
                      Uri(scheme: 'mailto', path: email).toString(),
                    ),
                    icon: const Icon(Icons.email_outlined),
                    label: Text(email),
                  ),
                if (phone.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => openPortfolioLink(
                      context,
                      Uri(
                        scheme: 'tel',
                        path: phone.replaceAll(RegExp(r'[^+0-9]'), ''),
                      ).toString(),
                    ),
                    icon: const Icon(Icons.phone_outlined),
                    label: Text(phone),
                  ),
                if (location.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      location,
                      style: contactLabel?.copyWith(
                        color: theme.text,
                        fontWeight: FontWeight.w400,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController controller,
    int limit, {
    bool email = false,
    int lines = 1,
  }) {
    final theme = PortfolioTheme.of(context);
    return TextFormField(
      controller: controller,
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      maxLines: lines,
      maxLength: limit,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        counterText: '',
        filled: true,
        fillColor: theme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radius / 2),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Enter your ${label.toLowerCase()}.';
        }
        if (email &&
            !RegExp(
              r'^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$',
            ).hasMatch(value.trim())) {
          return 'Enter a valid email address.';
        }
        return null;
      },
    );
  }
}
