import 'package:pulumi/pulumi.dart' as pulumi;
import 'package:pulumi_appwrite/index.dart' as appwrite;

/// Provisions the Appwrite project behind the taskboard example:
/// a project with email/password auth, a `tasks` table in a TablesDB
/// database, and an `attachments` storage bucket.
///
/// Provisioning is two-phase because Appwrite has two credential types,
/// and both phases use the default provider (configured from stack
/// config), switched between steps:
///
/// 1. With `appwrite:apiKey` + `appwrite:organizationApiKey` set to an
///    **organization API key** (and `appwrite:organizationId`), run
///    `pulumi up` with `taskboard:includeProjectResources` unset/false:
///    only the project is created.
/// 2. Create a **project API key** for the project (the API no longer
///    exposes key creation — the provider's `ProjectKey` resource can
///    only import existing keys, without their secret — so mint it in
///    the Appwrite Console or with an organization key via
///    `POST /organization/projects/<id>/keys`), then set
///    `appwrite:apiKey` to it, set `taskboard:includeProjectResources`
///    to `true`, and run `pulumi up` again: auth methods, platform,
///    bucket, database, table, and columns are created with the
///    project key.
///
/// The TF provider requires `api_key` even for organization-scoped
/// calls, which is why phase 1 sets both keys to the organization key.
///
/// Optional stack config: `taskboard:region` (default `fra`),
/// `taskboard:projectId` (default `appwrite-taskboard`),
/// `taskboard:includeProjectResources` (phase gate, see above),
/// `appwrite:endpoint` (default `https://cloud.appwrite.io/v1`).
class AppwriteTaskboardStack extends pulumi.Stack {
  AppwriteTaskboardStack() {
    final config = pulumi.Config('appwrite');
    // Program-only settings live outside the provider namespace:
    // the engine rejects unknown keys in the `appwrite:` namespace
    // when configuring the default provider.
    final taskboard = pulumi.Config('taskboard');
    final region = taskboard.get('region') ?? 'fra';
    final projectId = taskboard.get('projectId') ?? 'appwrite-taskboard';

    // Phase 1: default provider, configured from stack config with the
    // organization API key (see class doc).
    final project = appwrite.Project(
      'taskboardProject',
      args: appwrite.ProjectArgs(
        projectId: projectId.output(),
        name: 'Appwrite Taskboard'.output(),
        region: region.output(),
      ),
    );

    // Phase 2 (see class doc): project-scoped resources, authenticated
    // with the project API key from stack config (`appwrite:apiKey`).
    if (taskboard.get('includeProjectResources') == 'true') {
      appwrite.ProjectAuthMethods(
        'taskboardAuthMethods',
        args: appwrite.ProjectAuthMethodsArgs(
          projectId: project.projectId,
          emailPassword: true.output(),
        ),
      );

      appwrite.ProjectPlatform(
        'taskboardWeb',
        args: appwrite.ProjectPlatformArgs(
          projectId: project.projectId,
          type: 'web'.output(),
          hostname: 'localhost'.output(),
        ),
      );

      appwrite.StorageBucket(
        'attachments',
        args: appwrite.StorageBucketArgs(
          projectId: project.projectId,
          name: 'attachments'.output(),
        ),
      );

      final database = appwrite.Tablesdb(
        'taskboard',
        args: appwrite.TablesdbArgs(
          projectId: project.projectId,
          name: 'taskboard'.output(),
        ),
      );

      final tasksTable = appwrite.TablesdbTable(
        'tasks',
        args: appwrite.TablesdbTableArgs(
          projectId: project.projectId,
          databaseId: database.tablesdbId,
          name: 'tasks'.output(),
        ),
      );

      appwrite.TablesdbColumn(
        'title',
        args: appwrite.TablesdbColumnArgs(
          projectId: project.projectId,
          databaseId: database.tablesdbId,
          tableId: tasksTable.tablesdbTableId,
          key: 'title'.output(),
          type: 'varchar'.output(),
          size: 255.output(),
          required: true.output(),
        ),
      );

      appwrite.TablesdbColumn(
        'completed',
        args: appwrite.TablesdbColumnArgs(
          projectId: project.projectId,
          databaseId: database.tablesdbId,
          tableId: tasksTable.tablesdbTableId,
          key: 'completed'.output(),
          type: 'boolean'.output(),
          required: false.output(),
          default_: 'false'.output(),
        ),
      );
    }

    registerOutputs(<String, Object?>{
      'endpoint': config.get('endpoint') ?? 'https://cloud.appwrite.io/v1',
      'projectId': project.projectId,
    });
  }
}
