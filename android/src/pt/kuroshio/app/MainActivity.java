package pt.kuroshio.app;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.DownloadListener;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

// Kuroshio para Android: mostra a app web (só de leitura) sem barra de endereço.
// O conteúdo vem sempre do site, por isso as melhorias da app chegam sem reinstalar o APK.
// O número APK_VERSION vai no user agent; a app web compara-o com version.json e,
// se houver APK novo, mostra "Instalar atualização" (o download abre no browser do telemóvel).
public class MainActivity extends Activity {
    static final int APK_VERSION = 1; // igual ao versionCode do APK
    static final String HOME = "https://tjam87.github.io/kuroshio-app/";
    private WebView web;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        web = new WebView(this);
        web.setBackgroundColor(0xff0b1726);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setUserAgentString(s.getUserAgentString() + " KuroshioAPK/" + APK_VERSION);
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return external(r.getUrl());
            }
            @SuppressWarnings("deprecation")
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, String url) {
                return external(Uri.parse(url));
            }
        });
        web.setDownloadListener(new DownloadListener() {
            @Override
            public void onDownloadStart(String url, String ua, String cd, String mime, long len) {
                open(Uri.parse(url));
            }
        });
        setContentView(web);
        if (state != null) web.restoreState(state);
        else web.loadUrl(HOME);
    }

    // Páginas da app ficam dentro da app; tudo o resto (incluindo o APK de atualização) abre no browser.
    private boolean external(Uri u) {
        String path = u.getPath() == null ? "" : u.getPath();
        boolean inside = "https".equals(u.getScheme()) && "tjam87.github.io".equals(u.getHost())
                && path.startsWith("/kuroshio-app/") && !path.endsWith(".apk");
        if (inside) return false;
        open(u);
        return true;
    }

    private void open(Uri u) {
        try { startActivity(new Intent(Intent.ACTION_VIEW, u)); } catch (Exception ignored) { }
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    public void onBackPressed() {
        if (web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }
}
