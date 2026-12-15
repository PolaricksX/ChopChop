# Web Programming III - Milestone 5

Repository link: https://github.com/PolaricksX/ChopChop
Link to the PR `feature/milestone-5-aspire-azure` → `main`: https://github.com/PolaricksX/ChopChop/pull/119
`milestone-5-aspire-azure` branch link: https://github.com/PolaricksX/ChopChop/tree/feature/milestone-5-aspire-azure

## Architecture diagram and boundary rationale

https://github.com/PolaricksX/ChopChop/blob/feature/milestone-5-aspire-azure/docs/architecture-milestone-5.md

## Azure evidence

- Public URLs:
  - Client: https://client.bluesea-84432440.canadacentral.azurecontainerapps.io/
  - Recipes API: https://recipes.bluesea-84432440.canadacentral.azurecontainerapps.io/
  - Cookbook API: https://cookbook.bluesea-84432440.canadacentral.azurecontainerapps.io/
- Teardown note: after the demo, run `aspire destroy` or delete the resource group `[resource group name]` in the Azure portal.

## Test and CI results

- `dotnet build`:
- ![dotnet build command output](./Tests_and_CI_Results/dotnet_build.png)
- `dotnet test`:
- ![dotnet test command output](./Tests_and_CI_Results/dotnet_test.png)
- Local `aspire run`: all 13 resources healthy, see the evidence comment on [#115](https://github.com/PolaricksX/ChopChop/issues/115)
- CI pipeline: https://github.com/PolaricksX/ChopChop/pull/119/checks ✅
- Post-deployment smoke check: `/health` returns Ok on the deployed APIs (checked 2026-12-07)

## Demo script

| Step | Action | Expected result |
|---|---|---|
| 1 | Open [client URL] and sign in with Auth0 | Home page with the signed-in user |
| 2 | Create and publish a recipe | Recipe appears in Browse |
| 3 | Save the recipe to a cookbook folder | Recipe appears in the Cookbook tab (Recipe Management → Cookbook) |
| 4 | Edge case: open [recipes API URL]/api/v1/recipes/mine without signing in | 401 Unauthorized |
| 5 | Open [recipes API URL]/health | Ok |
| 6 | Show the resource group in the Azure portal | All container apps, registry and environment listed |

## Individual contribution summary

**Léa-Maude Montpetit**: Built the Recipe Management (#23) and Cookbook (#32) services with their React screens, profile picture upload (#88) and cross-device retrieval, and the Aspire AppHost (#115) that starts all 13 resources with one command, plus the architecture diagram. Hardest problems: an image library with unpatched vulnerabilities (switched to SkiaSharp) and every API crashing under Aspire because the Auth0 address was passed as a variable name instead of its value. Next time: agree on setting names and contracts with the team first.

**Vasken Poitras**: Across Milestones 1 through 5, I created database diagrams for most services, synthesized milestone findings and wrote the review while my agent remained blocked, and worked on the Pantry and Equipment services, which manage inventory and kitchen tools, respectively. In Milestone 4, I enforced least-privilege authorization for endpoints and resources across all eight services. As a follow-up, I added the Admin and Pro Chef roles to complete the authorization feature. In Milestone 5, I completed 5.1 and conducted an in-depth review of the application’s current state, correcting inaccurate information about the Pantry service.

**Milestone contributions (MS1-MS5) — Sean**
Across Milestones 1 through 5, Sean contributed to the project by setting up the assigned services and creating the initial outlines for the User and Mealplan services (MS1), as well as helping refine the project's skills and agents (MS2). He went on to build out the Mealplan and User services so users can create meal schedules and link data to their profiles (MS3). Finally, he created the Auth0 tenants to configure routes and user authentication (MS4), and set up the Azure resource group and deployments for the application (MS5).