{
  "name": "Connect",
  "slug": "connect",
  "unique": false,
  "assignable_to": "any",
  "use_default_actions": true,
  "selectors": {
    "category": "Database",
    "imported": false,
    "provider": "Azure",
    "sub_category": "Relational Database"
  },
  "attributes": {
    "schema": {
      "type": "object",
      "$schema": "http://json-schema.org/draft-07/schema#",
      "required": [],
      "properties": {
        "permissions": {
          "type": "object",
          "title": "Permissions",
          "description": "What this application's MySQL user can do on the database. At least one",
          "properties": {
            "read": {
              "type": "boolean",
              "title": "Read",
              "description": "SELECT, SHOW VIEW, CREATE TEMPORARY TABLES, EXECUTE",
              "default": true
            },
            "write": {
              "type": "boolean",
              "title": "Write",
              "description": "INSERT, UPDATE, DELETE (never TRUNCATE)",
              "default": false
            },
            "migrations": {
              "type": "boolean",
              "title": "Migrations",
              "description": "Schema changes: CREATE, ALTER, INDEX, DROP, REFERENCES, views, routines, triggers, events",
              "default": false
            }
          },
          "editableOn": ["create"],
          "visibleOn": ["create", "read"],
          "order": 1
        },
        "rotate_password": {
          "type": "boolean",
          "title": "Rotate password",
          "description": "Check and save to give the application's user a new password. Redeploy the application afterwards: the old password stops working at once",
          "default": false,
          "editableOn": ["update"],
          "visibleOn": ["update"],
          "order": 2
        },
        "mysql_host": {
          "type": "string",
          "title": "Host",
          "description": "Server hostname, exported as <SERVICE_SLUG>_MYSQL_HOST",
          "export": true,
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 3
        },
        "mysql_port": {
          "type": "string",
          "title": "Port",
          "description": "Server port, exported as <SERVICE_SLUG>_MYSQL_PORT",
          "export": true,
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 4
        },
        "mysql_database": {
          "type": "string",
          "title": "Database",
          "description": "Database name, exported as <SERVICE_SLUG>_MYSQL_DATABASE",
          "export": true,
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 5
        },
        "mysql_username": {
          "type": "string",
          "title": "Username",
          "description": "This link's MySQL user, exported as <SERVICE_SLUG>_MYSQL_USERNAME",
          "export": true,
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 6
        },
        "mysql_password": {
          "type": "string",
          "title": "Password",
          "description": "This link's MySQL password, exported as the secret <SERVICE_SLUG>_MYSQL_PASSWORD",
          "export": {"type": "environment_variable", "secret": true},
          "secret": true,
          "visibleOn": [],
          "editableOn": [],
          "order": 7
        },
        "mysql_jdbc_url": {
          "type": "string",
          "title": "JDBC URL",
          "description": "jdbc:mysql URL with TLS required and no credentials, exported as <SERVICE_SLUG>_MYSQL_JDBC_URL",
          "export": true,
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 8
        }
      }
    },
    "values": {}
  }
}
