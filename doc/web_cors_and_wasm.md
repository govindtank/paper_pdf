# Flutter Web WASM & CORS Setup

Because `paper_pdf` renders PDFs using PDFium via `pdfrx`, Flutter Web builds require two things to work smoothly in production:

## 1. PDFium WASM Module

`pdfrx` loads `pdfium.wasm` on Flutter Web. Refer to the [`pdfrx` Web setup documentation](https://pub.dev/packages/pdfrx) to verify your `web/` directory includes the WASM assets (or configure `Pdfrx.pdfiumWasmModulesUrl` if hosting them from a CDN).

## 2. Handling Remote PDF CORS Restrictions

Browsers block direct `fetch` requests to PDF URLs hosted on domains that do not emit permissive `Access-Control-Allow-Origin` headers.

Use either `corsProxyUrl` or `urlTransformer` on `PaperPdfSource.network`:

```dart
PaperPdfViewer.network(
  'https://example.com/private-report.pdf',
  corsProxyUrl: 'https://your-proxy.example.com/fetch?url={url}',
);
```

When `{url}` is present, it is replaced with the URL-encoded target PDF URL; otherwise the encoded target URL is appended directly to `corsProxyUrl`.

For authenticated endpoints, ensure your server/proxy allows:
- `Access-Control-Allow-Headers: Authorization, Range`
- `Access-Control-Expose-Headers: Accept-Ranges, Content-Length, Content-Range`
