{
  "name": "Test Connection from Admin",
  "slug": "test-connection-from-admin",
  "type": "custom",
  "annotations": {},
  "retryable": true,
  "parameters": {
    "schema": {
      "type": "object",
      "required": [],
      "properties": {}
    },
    "values": {}
  },
  "results": {
    "schema": {
      "type": "object",
      "required": [],
      "properties": {
        "status": {
          "type": "string",
          "title": "Status",
          "description": "Result of connecting with the admin credentials and checking that the database exists"
        }
      }
    },
    "values": {}
  }
}
