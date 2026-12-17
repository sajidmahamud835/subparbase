REVOKE CONNECT ON DATABASE postgres, template1 FROM PUBLIC;

CREATE DATABASE subparbase_meta;
REVOKE CONNECT ON DATABASE subparbase_meta FROM PUBLIC;

\connect subparbase_meta

CREATE TABLE organizations (
    slug text PRIMARY KEY CHECK (slug ~ '^[a-z][a-z0-9-]{0,23}$'),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE projects (
    organization_slug text NOT NULL REFERENCES organizations (slug),
    slug text NOT NULL CHECK (slug ~ '^[a-z][a-z0-9-]{0,23}$'),
    database_name name NOT NULL UNIQUE,
    role_name name NOT NULL UNIQUE,
    status text NOT NULL DEFAULT 'provisioning' CHECK (status IN ('provisioning', 'active')),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (organization_slug, slug)
);
