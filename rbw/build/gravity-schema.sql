-- Pi-hole v6 gravity database schema (minimum working set).
-- Created by the RBW post-install script on first start.
-- type=1 = denylist (blocked domains)

PRAGMA journal_mode=WAL;

CREATE TABLE IF NOT EXISTS domainlist (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type INTEGER NOT NULL DEFAULT 1,
    domain TEXT NOT NULL,
    enabled INTEGER NOT NULL DEFAULT 1,
    comment TEXT DEFAULT ''
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_domainlist_domain ON domainlist(domain);
CREATE INDEX IF NOT EXISTS idx_domainlist_type ON domainlist(type);

-- Lista inicial de dominios de bloqueo (ejemplos, ampliables desde la UI)
INSERT OR IGNORE INTO domainlist (type, domain, enabled, comment) VALUES
(1, 'doubleclick.net', 1, 'Red de anuncios DoubleClick'),
(1, 'googlesyndication.com', 1, 'Red de anuncios Google'),
(1, 'ads.google.com', 1, 'Anuncios Google'),
(1, 'ad.doubleclick.net', 1, 'Servidor de anuncios DoubleClick'),
(1, 'pagead2.googlesyndication.com', 1, 'Anuncios Google'),
(1, 'googleadservices.com', 1, 'Servicios de anuncios Google');
