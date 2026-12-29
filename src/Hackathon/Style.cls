/// <p>Iteration 003 — web-ui. The <b>shared portal-flavored stylesheet</b> for the
/// organizer admin pages, served as its own <class>%CSP.Page</class> so the repo
/// stays pure ObjectScript (no static-file copying added to the image build). Each
/// admin page links it with <b>&lt;link rel="stylesheet" href="Hackathon.Style.cls"&gt;</b>.</p>
///
/// <p><method>OnPage</method> writes ~50 lines approximating the modern (white)
/// Management Portal: a white banner with a teal left accent, a grey context strip,
/// boxed left-nav links (indigo on hover), and white content panels with grey header
/// bars. Palette: teal <b>#00A9B7</b>, indigo <b>#3B3FCC</b>, grey headers
/// <b>#f4f4f4</b>, borders <b>#d9d9d9</b>. Served from the app's own origin so
/// styling works offline.</p>
Class Hackathon.Style Extends %CSP.Page
{

/// Set the content type before any output is buffered.
ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	Set %response.ContentType = "text/css"
	Set %response.CharSet = "utf-8"
	Return 1
}

/// Write the shared portal-flavored CSS.
ClassMethod OnPage() As %Status
{
	Write ":root{--teal:#00A9B7;--indigo:#3B3FCC;--grey-head:#f4f4f4;--border:#d9d9d9;--text:#1a1a1a;--muted:#6b6b6b;}",!
	Write "*{box-sizing:border-box;}",!
	Write "body{margin:0;font-family:'Segoe UI',Arial,sans-serif;background:#fff;color:var(--text);font-size:14px;}",!
	Write ".banner{display:flex;align-items:center;background:#fff;border-bottom:1px solid var(--border);height:52px;}",!
	Write ".banner-accent{width:6px;align-self:stretch;background:var(--teal);}",!
	Write ".banner-title{font-size:18px;font-weight:700;margin:0 24px;}",!
	Write ".banner-nav{flex:1;}",!
	Write ".banner-nav a{font-weight:700;color:var(--text);text-decoration:none;margin-right:18px;}",!
	Write ".banner-nav a:hover{color:var(--indigo);}",!
	Write ".btn-logout{margin-right:18px;padding:6px 14px;border:1px solid var(--indigo);color:var(--indigo);border-radius:3px;text-decoration:none;font-weight:600;}",!
	Write ".btn-logout:hover{background:var(--indigo);color:#fff;}",!
	Write ".context{background:var(--grey-head);border-bottom:1px solid var(--border);padding:7px 24px;}",!
	Write ".context a{color:var(--teal);text-decoration:none;}",!
	Write ".context a:hover{text-decoration:underline;}",!
	Write ".layout{display:flex;gap:20px;padding:20px 24px;align-items:flex-start;}",!
	Write ".leftnav{width:230px;flex:none;}",!
	Write ".nav-group-title{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.06em;color:var(--muted);margin:0 0 8px 2px;}",!
	Write ".nav-item{display:flex;justify-content:space-between;align-items:center;background:#fff;border:1px solid var(--border);border-left:3px solid var(--border);padding:10px 12px;margin-bottom:8px;font-weight:700;color:var(--text);text-decoration:none;}",!
	Write ".nav-item:hover{border-left-color:var(--indigo);color:var(--indigo);}",!
	Write ".newtab{color:var(--teal);font-weight:700;margin-left:6px;}",!
	Write ".content{flex:1;display:flex;flex-direction:column;gap:18px;}",!
	Write ".panel{background:#fff;border:1px solid var(--border);}",!
	Write ".panel-header{background:var(--grey-head);border-bottom:1px solid var(--border);padding:9px 14px;font-weight:700;}",!
	Write ".panel-body{padding:14px;line-height:1.5;}",!
	Write ".panel-body p{margin:0 0 10px;}",!
	Write ".panel-body p:last-child{margin-bottom:0;}",!
	Write "code{background:var(--grey-head);border:1px solid var(--border);border-radius:3px;padding:1px 5px;font-size:13px;}",!
	Write ".muted{color:var(--muted);}",!
	// Iteration 004 — participants page: active nav item, create form, grid, banners.
	Write ".nav-item.active{border-left-color:var(--teal);color:var(--teal);background:var(--grey-head);}",!
	Write ".panel-ok .panel-header{border-left:4px solid var(--teal);}",!
	Write ".panel-err .panel-header{border-left:4px solid #c62828;background:#fdecea;color:#8c1d16;}",!
	Write ".cred{font-family:'SF Mono',Consolas,monospace;font-size:28px;font-weight:700;letter-spacing:.18em;color:var(--indigo);background:var(--grey-head);border:1px solid var(--border);border-radius:3px;display:inline-block;padding:8px 18px;margin:4px 0 10px;}",!
	Write "details.create{margin-bottom:16px;}",!
	Write "details.create>summary{display:inline-block;cursor:pointer;padding:7px 14px;border:1px solid var(--indigo);color:var(--indigo);border-radius:3px;font-weight:600;list-style:none;}",!
	Write "details.create>summary::-webkit-details-marker{display:none;}",!
	Write "details.create>summary:hover{background:var(--indigo);color:#fff;}",!
	Write "details.create[open]>summary{background:var(--indigo);color:#fff;}",!
	Write ".create-form{display:flex;align-items:flex-end;gap:12px;margin-top:12px;flex-wrap:wrap;}",!
	Write ".create-form label{display:block;font-size:12px;font-weight:700;color:var(--muted);margin-bottom:4px;}",!
	Write ".create-form input[type=text]{padding:7px 9px;border:1px solid var(--border);border-radius:3px;font-size:14px;min-width:220px;}",!
	Write ".create-form button{padding:8px 16px;background:var(--teal);color:#fff;border:none;border-radius:3px;font-weight:700;cursor:pointer;}",!
	Write ".create-form button:hover{background:#008c98;}",!
	Write "table.grid{width:100%;border-collapse:collapse;}",!
	Write "table.grid th{text-align:left;background:var(--grey-head);border-bottom:1px solid var(--border);padding:8px 10px;font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);}",!
	Write "table.grid td{padding:8px 10px;border-bottom:1px solid var(--border);}",!
	Write "table.grid tr:hover td{background:#fafafa;}",!
	// Iteration 005 — participant welcome page: single readable column, address chip,
	// credential placeholders, curl command blocks with a copy button, warn panel.
	Write ".content.prose{max-width:820px;}",!
	Write ".panel-body a{color:var(--teal);}",!
	Write ".ext-link{font-weight:700;text-decoration:none;}",!
	Write ".ext-link:hover{text-decoration:underline;}",!
	Write ".addr{display:inline-block;font-family:'SF Mono',Consolas,monospace;font-size:17px;font-weight:700;color:var(--indigo);background:var(--grey-head);border:1px solid var(--border);border-radius:3px;padding:7px 14px;word-break:break-all;}",!
	Write ".ph{font-family:'SF Mono',Consolas,monospace;font-weight:700;color:#b35c00;background:#fff4e5;border:1px solid #f0c893;border-radius:3px;padding:0 4px;}",!
	Write ".panel.warn .panel-header{border-left:4px solid #e0a106;background:#fff8e6;}",!
	Write ".cmd{position:relative;margin:0 0 10px;}",!
	Write "pre.curl{margin:0;background:#1e2430;color:#e6edf3;border-radius:4px;padding:14px 16px;overflow-x:auto;font-family:'SF Mono',Consolas,monospace;font-size:13px;line-height:1.5;white-space:pre-wrap;word-break:break-word;}",!
	Write "pre.curl .base{color:#7fd6de;}",!
	Write "pre.curl .ph{background:transparent;border:none;color:#ffcf8a;padding:0;}",!
	Write ".copy-btn{position:absolute;top:8px;right:8px;padding:4px 10px;font-size:12px;font-weight:700;color:#e6edf3;background:rgba(255,255,255,.12);border:1px solid rgba(255,255,255,.25);border-radius:3px;cursor:pointer;}",!
	Write ".copy-btn:hover{background:rgba(255,255,255,.22);}",!
	Return $$$OK
}

}
