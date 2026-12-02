{
  "name": "Azure MySQL",
  "slug": "azure-mysql",
  "type": "dependency",
  "unique": false,
  "assignable_to": "any",
  "use_default_actions": true,
  "available_actions": ["test-connection-from-admin"],
  "available_links": ["connect"],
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
        "create_database": {
          "type": "boolean",
          "title": "Create database",
          "description": "On: create the database. Off: attach a database that already exists on the server, only if the installation allows it (it is never dropped by this service)",
          "default": true,
          "editableOn": ["create"],
          "visibleOn": ["create", "read"],
          "order": 1
        },
        "database_name": {
          "type": "string",
          "title": "Database name",
          "description": "Name of the database on the server. Leave empty to derive it from the service name. Letters, digits and underscores, starting with a letter; up to 64 characters",
          "pattern": "^$|^[A-Za-z][A-Za-z0-9_]{0,63}$",
          "editableOn": ["create"],
          "visibleOn": ["create", "read"],
          "order": 2
        },
        "collation": {
          "type": "string",
          "title": "Collation",
          "description": "Collation of a new database (ignored when attaching). The character set follows from it. The utf8mb4_0900_* collations need MySQL 8.0",
          "enum": ["utf8mb4_0900_ai_ci", "utf8mb4_unicode_ci", "utf8mb4_general_ci", "utf8mb4_bin", "latin1_swedish_ci"],
          "default": "utf8mb4_unicode_ci",
          "editableOn": ["create"],
          "visibleOn": ["create", "read"],
          "order": 3
        },
        "hostname": {
          "type": "string",
          "title": "Server",
          "description": "Flexible Server that holds the database",
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 4
        },
        "port": {
          "type": "integer",
          "title": "Port",
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 5
        },
        "character_set": {
          "type": "string",
          "title": "Character set",
          "visibleOn": ["read"],
          "editableOn": [],
          "order": 6
        }
      }
    },
    "values": {}
  }
}
