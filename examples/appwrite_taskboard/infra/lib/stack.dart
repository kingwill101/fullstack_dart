import 'package:pulumi/pulumi.dart' as pulumi;
import 'package:pulumi_appwrite/index.dart' as appwrite;
import 'package:pulumi_appwrite/providers.dart' as appwrite_providers;

/// Provisions the Appwrite project behind the taskboard example:
/// a project with email/password auth, a `tasks` table in a TablesDB
/// database, and an `attachments` storage bucket.
///
/// Required stack config:
/// - `appwrite:organizationId`
/// - `appwrite:organizationApiKey` (set with `--secret`)
///
/// Optional: `appwrite:region` (default `fra`), `appwrite:projectId`
/// (default `appwrite-taskboard`).
class AppwriteTaskboardStack extends pulumi.Stack {
  AppwriteTaskboardStack() {
    final config = pulumi.Config('appwrite');
    final organizationId = config.require('organizationId');
    final organizationApiKey = config.require('organizationApiKey');
    final region = config.get('region') ?? 'fra';
    final projectId = config.get('projectId') ?? 'appwrite-taskboard';

    final provider = appwrite_providers.ProviderProvider(
      'appwrite',
      args: appwrite_providers.ProviderArgs(
        endpoint: 'https://cloud.appwrite.io/v1'.output(),
        organizationId: organizationId.output(),
        organizationApiKey: organizationApiKey.output(),
      ),
    );
    final options = pulumi.CustomResourceOptions(provider: provider);

    final project = appwrite.Project(
      'taskboardProject',
      args: appwrite.ProjectArgs(
        projectId: projectId.output(),
        name: 'Appwrite Taskboard'.output(),
        region: region.output(),
      ),
      options: options,
    );

    appwrite.ProjectAuthMethods(
      'taskboardAuthMethods',
      args: appwrite.ProjectAuthMethodsArgs(
        projectId: project.projectId,
        emailPassword: true.output(),
      ),
      options: options,
    );

    appwrite.ProjectPlatform(
      'taskboardWeb',
      args: appwrite.ProjectPlatformArgs(
        projectId: project.projectId,
        type: 'web'.output(),
        hostname: 'localhost'.output(),
      ),
      options: options,
    );

    appwrite.StorageBucket(
      'attachments',
      args: appwrite.StorageBucketArgs(
        projectId: project.projectId,
        name: 'attachments'.output(),
      ),
      options: options,
    );

    final database = appwrite.Tablesdb(
      'taskboard',
      args: appwrite.TablesdbArgs(
        projectId: project.projectId,
        name: 'taskboard'.output(),
      ),
      options: options,
    );

    final tasksTable = appwrite.TablesdbTable(
      'tasks',
      args: appwrite.TablesdbTableArgs(
        projectId: project.projectId,
        databaseId: database.tablesdbId,
        name: 'tasks'.output(),
      ),
      options: options,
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
      options: options,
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
      options: options,
    );

    registerOutputs(<String, Object?>{
      'endpoint': 'https://cloud.appwrite.io/v1',
      'projectId': project.projectId,
    });
  }
}
