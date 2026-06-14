String defaultBaseUrl() {
  final host = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
  return 'http://$host:8000';
}
