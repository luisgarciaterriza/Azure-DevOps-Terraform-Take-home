
---

## `QUESTIONS.md`

```markdown
# Middle-earth DevOps – Questions

Please answer briefly in your own words. Bullet points or short paragraphs are fine.

---

## 1. Terraform design

- How did you approach the dev/prod split?

  I have approached this dev/prod split based on several things:
    - Dev infrastructure should not be in the same Azure subscription as Prod infrastructure. This is a best practice principle that ensures isolation, reduced blast radius and resource management simplicity. 
    - Therefore, each environment will have its own tfstate. In this approach, for_each does not make sense. It would if it was just one tfstate and both environments were deployed in the same Azure Subscription. 
    - naming and address space is controlled by variable input and locals, selecting particular values depending on the variable "environment. 

- How would this approach scale if we later add a third realm (for example, **Rohan**)?
  Let's assume a new environment, "preproduction" (Rohan) is added. for that purpose there would be a new tfstate mapping to a new azure subscription. Variable constraints and locals should be adapted, but it would suffice by just adding "preprod" = "rohan" in the real-env mapping local and the new address space, which could be "10.1.0.0/16" as it has been foreseen already. Naming is already inplace to follow locals and variables properly depending on mapped values. 

---

## 2. CI/CD integration

- How would you plug this Terraform into a pipeline using **GitHub Actions** or **Azure DevOps**?
I would build a docker image containing the terraform binary and within a Github Action workflow, I would execute terraform with this code. 
- How would you:
  - Handle secrets (e.g. Azure credentials, state backend access)?
    The probable state backend would be Storage Account (Blob service). To authenticate to both the State backend and to deploy/operate the resources terraform is going to manage, I'd use a federated identity, using an user assigned managed identity, configured at the Azure DevOps Service Connection section. If that was not possible, I would consider (but prefer not to) using a Service Principal and store in a KeyVault referenced at Azure DevOps.
  - Prevent accidental prod deployments from a developer’s laptop?
  In the production subscription developers should not have credentials nor permissions to access production with administration/write permissions. all deployments should be done through the CICD (Either it is github actions, azure devops or jenkins) and its configured credentials, following a Git Standard for production promotion (Pull requests, peer-to-peer validation, etc)

---

## 3. AI usage

If you used AI tools (e.g. ChatGPT, Copilot), please answer:

- What did you use them for?
 I have used mainly Copilot. It's already installed in my IDE and it is suggesting comments or structures continuously. Only used it for comments and fixing structures. Also I have used the Terraform official documentation for the Azurerm provider version 3.90.0, and the official Azure documentation for pricing details (KeyVault tiers, for example).
- How did you validate or adjust the output?
Executing "terraform validate" after an initial "terraform init". There's also a syntax plugin in my IDE for terraform that helps identify syntax errors too. 
- Is there anything you chose not to use? Why?
I did not want to use Gemini/ChatGPT/Claude because in this situation it could make it look as if I didn't know the solutions or fixes for the presented cases. In a corporate environment I use LLMs for troubleshooting and for documentation as well (it's faster than reading the whole official documentation).

---

## 4. If you had more time…

If you had another few hours, what would you improve or refactor in your solution?
(Structure, modules, linting, testing, naming, documentation, anything you like.)

Considering that some parts of the architecture are repeatable in other architectures, I'd try to build modules for KeyVault, AppService (for plan and app), and maybe even Vnet (depending on how it is managed in the organization).
Naming may be improved, defining common prefixes identifying better the architecture and the team. There could be more tags to be required to identity architectures and distribute costs. The structure of the terraform files could be improved by segregating per a function basis. 
I'd split resource declarations into several files in a way that it would be easier to read the code and find resource's definition. For instance, a file "appservice.tf" for all the app-service related resources, another one for IAM ("rbac.tf" or "iam.tf") where I'd declare the UAMI, role definitions and assignments (in case there were to be declared, of course), etc. 
Testing in CICD should be implemented as well, for example, to ensure no resources are deleted during the apply step. 
I'd document each resource, draw a picture of the architecture at high-level, etc.
