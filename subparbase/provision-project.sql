\getenv project_password PROJECT_PASSWORD

SELECT format('proj_%s_%s', :'organization', :'project') AS project_db,
       format('role_%s_%s', :'organization', :'project') AS project_role
\gset

-- CREATE DATABASE requires autocommit, so hold a session lock across provisioning statements.
SELECT pg_advisory_lock(hashtextextended(:'project_db', 0));

INSERT INTO organizations (slug) VALUES (:'organization')
ON CONFLICT (slug) DO NOTHING;

INSERT INTO projects (organization_slug, slug, database_name, role_name)
VALUES (:'organization', :'project', :'project_db', :'project_role')
ON CONFLICT (organization_slug, slug) DO NOTHING;

SELECT format(
    'CREATE ROLE %I NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS CONNECTION LIMIT 10 PASSWORD %L',
    :'project_role', :'project_password'
)
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'project_role')
\gexec
\unset project_password

-- Seal the database before allowing connections so PUBLIC never gets a connection window.
SELECT format('CREATE DATABASE %I ALLOW_CONNECTIONS false', :'project_db')
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'project_db')
\gexec

REVOKE ALL ON DATABASE :"project_db" FROM PUBLIC;
ALTER DATABASE :"project_db" SET statement_timeout = '10s';
ALTER DATABASE :"project_db" SET idle_in_transaction_session_timeout = '30s';
ALTER DATABASE :"project_db" SET lock_timeout = '5s';
ALTER DATABASE :"project_db" ALLOW_CONNECTIONS true;

-- Connecting to the new database releases the lock. The remaining grants are idempotent.
\connect :project_db

REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO :"project_role";
GRANT CONNECT ON DATABASE :"project_db" TO :"project_role";
ALTER ROLE :"project_role" LOGIN;

\connect subparbase_meta

UPDATE projects
SET status = 'active'
WHERE organization_slug = :'organization' AND slug = :'project'
RETURNING organization_slug, slug, database_name, role_name, status;
