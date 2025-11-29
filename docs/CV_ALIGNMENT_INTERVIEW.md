# AUTO1 Technical Interview - CV Alignment Guide
## Your Experience → Their Requirements → Your Talking Points

---

## Your CV Summary (What You Bring)

```
DAVID - 15+ Years Experience
├── Current: Deltek (DevOps Engineer)
│   ├── Elasticsearch: 10+ nodes, 3 clusters, production
│   ├── Jenkins: Daily use, pipelines, automation
│   ├── Ansible: ES configuration, deployments
│   ├── Terraform: VPC, DR, Security modules
│   ├── AWS: S3, EC2, VPC, IAM
│   └── Linux: RHEL administration
│
├── Previous: ING Bank (DevOps Engineer)
│   ├── Kubernetes: OpenShift (enterprise K8s)
│   ├── RHEL: Migrations in regulated environment
│   └── High-stakes: Financial services, compliance
│
└── Certifications
    ├── Linux+, LPIC-1
    ├── AWS Cloud Practitioner
    └── SUSE Certified Administrator
```

---

## AUTO1 Job Requirements → Your Experience Match

### REQUIREMENT 1: Elasticsearch Clusters (5+ Data Nodes)
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Hands-on experience                "I manage 10+ node ES clusters at         │
│   administrating Elasticsearch        Deltek across 3 environments -           │
│   clusters (5+ Data nodes)"           dev, staging, production."               │
│                                                                                 │
│  "Maintenance, support, and          "Daily responsibilities include:          │
│   ongoing performance                 • Cluster health monitoring              │
│   enhancements"                       • Performance tuning                     │
│                                       • Rolling upgrades                       │
│                                       • Troubleshooting slow queries"          │
│                                                                                 │
│  "System upgrades,                   "I've done multiple ES version            │
│   troubleshooting"                    upgrades - 7.x to 8.x - with            │
│                                       zero downtime using rolling              │
│                                       restart procedures."                     │
│                                                                                 │
│  "Log ingestion and                  "I troubleshoot ingestion daily -         │
│   communication issues"               bulk rejections, mapping                 │
│                                       conflicts, consumer lag."                │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"At Deltek, I manage production ES clusters with 10+ nodes. My daily work 
includes monitoring cluster health through Kibana, managing index lifecycles,
performing rolling upgrades with zero downtime, and troubleshooting issues 
like bulk rejections or slow queries. I've upgraded clusters from 7.x to 8.x
following proper procedures - disable allocation, restart sequentially, 
re-enable, verify green."
```

### REQUIREMENT 2: ILM, Mappings, Lifecycle Management
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Data retention and life            "I've implemented ILM policies:           │
│   cycle management"                   • Hot phase: active indexing             │
│                                       • Warm phase: read-only, merged          │
│                                       • Delete after retention period"         │
│                                                                                 │
│  "Index and Datastream               "I design index templates with            │
│   mappings"                           proper mappings - keyword for            │
│                                       filtering, text for search,              │
│                                       geo_point for location queries."         │
│                                                                                 │
│  "Perform database backups,          "SLM configured for daily snapshots       │
│   migrations, upgrades"               to S3. I've done restore tests           │
│                                       to verify backups work."                 │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I manage the full index lifecycle. I create ILM policies - for logs, we 
rollover at 50GB or 7 days, move to warm tier after a week with shrink and 
forcemerge to save space, then delete after 90 days. For mappings, I design 
templates with appropriate field types - keyword for exact match filtering, 
text with keyword subfield when we need both search and aggregations. 
Snapshots go to S3 daily via SLM, and I've tested restores to verify they work."
```

### REQUIREMENT 3: Kafka, Logstash, Beats Operations
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Hands-on experience in             "Our pipeline: Filebeat → Kafka →         │
│   operations of Kafka,                Logstash → ES. I monitor consumer        │
│   Logstash, Beats"                    lag, troubleshoot ingestion."            │
│                                                                                 │
│  "Queuing systems and data           "Kafka buffers our log data. This         │
│   streams in production               decouples apps from ES - if ES           │
│   (Kafka, SQS, etc.)"                 needs maintenance, messages queue        │
│                                       safely in Kafka."                        │
│                                                                                 │
│  "Design and develop scalable        "I've designed ETL pipelines in           │
│   data pipelines"                     Logstash - parsing, enrichment,          │
│                                       type conversion, routing to              │
│                                       different indices."                      │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"Our data pipeline uses Kafka as a buffer between applications and Elasticsearch.
This is critical because it decouples producers from consumers - during ES 
maintenance or traffic spikes, messages queue in Kafka instead of being lost.
Logstash consumes from Kafka topics, transforms the data - parsing JSON, 
converting field types, adding metadata - then indexes to ES. I monitor 
consumer lag to catch ingestion issues early."
```

### REQUIREMENT 4: AWS Expert
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "AWS Expert"                        "I work with AWS daily:                   │
│                                       • S3 for ES snapshots                    │
│                                       • EC2 for infrastructure                 │
│                                       • VPC design (public/private)            │
│                                       • IAM roles and policies"                │
│                                                                                 │
│  "Scale, script and maintain         "Terraform modules for AWS:               │
│   development and production          • VPC with proper subnet design          │
│   platform foundation with            • Security groups                        │
│   AWS and GCP"                        • IAM with least privilege               │
│                                       • DR infrastructure"                     │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I use AWS daily for our ES infrastructure. S3 stores our snapshots with 
lifecycle policies for cost management. I've built Terraform modules for 
VPC design - public subnets for load balancers, private subnets for data 
workloads, proper routing through NAT gateways. IAM follows least privilege -
each component gets only the permissions it needs. Our ES nodes have a role 
that allows S3 access to specifically our snapshot bucket, nothing more."
```

### REQUIREMENT 5: Kubernetes / Docker Orchestration
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Docker orchestration engines       "At ING Bank, I worked with               │
│   (ECS, Kubernetes)"                  OpenShift - enterprise Kubernetes.       │
│                                       Deployments, StatefulSets,               │
│                                       troubleshooting pod issues."             │
│                                                                                 │
│  "Significant experience             "I use Docker for containerized           │
│   with Docker"                        workloads. Understanding of              │
│                                       images, layers, networking,              │
│                                       volumes."                                │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I have Kubernetes experience from ING Bank where we used OpenShift. I 
understand the core concepts - Deployments for stateless apps, StatefulSets 
for databases like Elasticsearch where you need stable identities and 
persistent storage. For ES on Kubernetes, StatefulSet is essential because 
each node needs a predictable hostname for cluster discovery and its own 
persistent volume that survives restarts."

NOTE: Be honest that ECS is new, but concepts transfer:
"I haven't worked with ECS specifically, but the concepts map well - task 
definitions are similar to pod specs, services handle load balancing. I'm 
confident I can pick it up quickly."
```

### REQUIREMENT 6: Terraform / Infrastructure as Code
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Significant experience with        "I use Terraform daily at Deltek:         │
│   Terraform or CloudFormation"        • VPC module                             │
│                                       • DR module                              │
│                                       • Security module                        │
│                                       • S3 backend with DynamoDB locking"      │
│                                                                                 │
│  "100+ Terraform repositories        "I saw your tech blog about KICS          │
│   with KICS scanning"                 scanning on Terraform PRs. We do         │
│   (from their tech blog)              similar - scan for security issues       │
│                                       before apply."                           │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"Terraform is central to our infrastructure. I've built reusable modules - 
VPC with proper subnet design, disaster recovery resources, security 
configurations with IAM. We use S3 backend with DynamoDB locking for state 
management - this enables team collaboration and prevents concurrent 
modifications. All changes go through Jenkins - terraform plan, review the 
output, then apply after approval for production."

REFERENCE THEIR TECH BLOG:
"I read your tech blog about KICS integration - scanning Terraform on PRs 
and blocking HIGH severity issues. That's exactly the shift-left security 
approach we should have. We do similar validation but I like how you've 
automated the blocking."
```

### REQUIREMENT 7: Jenkins CI/CD
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Creating CI/CD pipelines           "Jenkins is our deployment platform.      │
│   preferably using Jenkins"           I create pipelines for:                  │
│                                       • ES operations (rolling restart)        │
│                                       • Terraform (plan/apply)                 │
│                                       • Application deployments"               │
│                                                                                 │
│  "Jenkins on EBS for                 "I read about your migration from         │
│   performance"                        EFS to EBS for Jenkins - 3x              │
│   (from their tech blog)              performance improvement on               │
│                                       multibranch scans. Good example          │
│                                       of understanding the actual              │
│                                       bottleneck."                             │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"Jenkins is our CI/CD platform. I've built pipelines for ES operations - 
rolling restarts with pre-flight checks, snapshot automation, health 
monitoring. For infrastructure, we have terraform plan as a PR check, then 
apply after approval. The pipeline pattern ensures consistency - same steps 
every time, full audit log, can require approval gates for production."

REFERENCE THEIR TECH BLOG:
"I saw your post about migrating Jenkins storage from EFS to EBS - the 
multibranch scan time dropped from 5 minutes to 4 seconds. That's a great 
example of identifying the real bottleneck instead of just throwing more 
resources at the problem."
```

### REQUIREMENT 8: Kibana Alerting
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Kibana alerts knowledge            "I use Kibana for dashboards and          │
│   is a plus"                          alerting:                                │
│                                       • Cluster health alerts                  │
│                                       • Error rate thresholds                  │
│                                       • Search latency monitoring"             │
│                                                                                 │
│  "Migrated from ElastAlert           "I read Ayd's post about migrating        │
│   to Kibana Alerting"                 to Kibana Alerting with GitOps.          │
│   (from their tech blog)              That bi-directional sync between         │
│                                       Git and Kibana UI is clever."            │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I create Kibana dashboards for cluster health, ingestion rates, and search 
performance. For alerting, I've set up rules for error rate spikes, cluster 
status changes, and latency thresholds. The alerts integrate with our 
notification systems."

REFERENCE THEIR TECH BLOG:
"I read Ayd Asraf's post about migrating from ElastAlert to native Kibana 
Alerting with bi-directional GitOps. Managing alerts as code is the right 
approach - version controlled, reviewable, consistent across environments. 
The custom re-alerting feature you built shows engineering maturity."
```

### REQUIREMENT 9: Linux Administration
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "4+ years experience in             "15+ years in Linux/Unix:                 │
│   Linux/Unix environment"             • RHEL at ING Bank (migrations)          │
│                                       • Daily Linux administration             │
│                                       • Shell scripting                        │
│                                       • System troubleshooting"                │
│                                                                                 │
│  "System management tools            "Started with manual administration,      │
│   (Salt, Chef, etc.)"                 then configuration management.           │
│                                       Now: Ansible for configuration,          │
│                                       Terraform for provisioning."             │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I have 15+ years in Linux environments. At ING Bank, I did RHEL migrations 
in a regulated financial environment - that taught me to be careful, test 
thoroughly, have rollback plans. I'm certified in Linux+ and LPIC-1. I've 
evolved from manual administration to configuration management with Ansible 
and infrastructure as code with Terraform."
```

### REQUIREMENT 10: Python Scripting
```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  THEIR NEED                          YOUR EXPERIENCE                            │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  "Familiar with programming          "I use Python for ES automation:          │
│   languages: PHP, Python, Java"       • Health check scripts                   │
│                                       • ILM status verification                │
│                                       • Snapshot management                    │
│                                       • Reporting scripts"                     │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

TALKING POINT:
"I write Python scripts for ES administration - health checks, ILM status 
verification, snapshot management. For example, I have a script that checks 
cluster health, lists unassigned shards, and verifies ILM policies are 
running correctly. Not a Python developer, but comfortable writing 
automation scripts."
```

---

## Questions THEY Will Ask YOU

### "Tell me about yourself"
```
"I'm David, DevOps engineer with 15 years experience. Currently at Deltek 
where I specialize in Elasticsearch - managing 10+ node production clusters, 
building data pipelines with Kafka and Logstash, automating operations with 
Jenkins. Before that, ING Bank where I worked with OpenShift and RHEL in 
regulated finance.

I'm looking for a role where Elasticsearch is central to the business - at 
Deltek, ES supports infrastructure, but at AUTO1, search IS the product. 
Your vehicle search platform, the scale of 800+ microservices, billions of 
logs - that's the challenge I want."
```

### "Why AUTO1?"
```
"Three reasons:

1. Search is your product, not just infrastructure. When users search for 
   'BMW under €30,000 near Berlin', that query goes to Elasticsearch. 
   Performance directly impacts customer experience and revenue.

2. Engineering culture. I read your tech blog - the ElastAlert to Kibana 
   migration, KICS for Terraform scanning, Jenkins EBS optimization. That 
   shows a team that solves problems properly, not just quick fixes.

3. Scale. 800+ microservices, billions of logs, multiple countries. That's 
   the level of complexity where my experience adds value."
```

### "Walk me through your current ES setup"
```
"At Deltek, I manage Elasticsearch clusters across three environments with 
10+ nodes in production.

Infrastructure: Terraform provisions the AWS resources - VPCs, EC2 instances, 
S3 for snapshots. State stored in S3 with DynamoDB locking.

Data flow: Applications → Filebeat → Kafka → Logstash → Elasticsearch. 
Kafka buffers the data, Logstash transforms and enriches, ES indexes.

Operations: All through Jenkins pipelines. Rolling restarts follow the 
proper procedure - pre-flight health check, disable allocation, restart 
nodes sequentially, re-enable allocation, verify green. Snapshots run daily 
via SLM to S3.

Monitoring: Kibana dashboards for cluster health, ingestion rates, search 
latency. Alerts for error spikes and cluster issues."
```

### "How do you handle ES upgrades?"
```
"Rolling upgrade procedure:

1. Pre-check: Cluster must be GREEN. Take a snapshot backup.

2. Disable shard allocation: PUT _cluster/settings with 
   cluster.routing.allocation.enable: primaries. This prevents ES from 
   trying to rebalance during the upgrade.

3. Upgrade one node at a time: Stop ES, upgrade package, start ES, wait 
   for node to rejoin cluster. Verify with _cat/nodes.

4. After all nodes: Re-enable allocation, wait for GREEN.

5. Verify: Check version, cluster health, run some test queries.

At Deltek, this is a Jenkins pipeline with DRY_RUN option for testing. 
Each step has validation before proceeding."
```

### "Cluster goes RED - what do you do?"
```
"Don't panic - RED means some primary shards are unassigned, but the 
cluster is still partially functional.

1. Assess scope: GET _cluster/health shows how many shards affected. 
   GET _cat/indices?health=red shows which indices.

2. Find unassigned shards: GET _cat/shards with state filter. Identify 
   if it's primaries or replicas.

3. Understand why: GET _cluster/allocation/explain tells me exactly why 
   shards can't be allocated - disk full, node down, allocation disabled.

4. Fix based on cause:
   - Node down: Investigate that node, bring it back or wait for timeout
   - Disk watermark: Free space or add storage
   - Corrupted shard: Restore from snapshot
   - Allocation disabled: Re-enable it

5. Monitor recovery: Watch _cluster/health until GREEN.

I've handled RED clusters at Deltek - most recent was a disk watermark 
issue. Resolved by deleting old indices and adjusting ILM retention policy."
```

### "Tell me about your Kafka experience"
```
"I work with Kafka in our log pipeline - it's the buffer between 
applications and Elasticsearch. My responsibilities:

- Monitor consumer lag: kafka-consumer-groups --describe shows if 
  Logstash is keeping up. High lag means either Logstash is slow or 
  ES is rejecting writes.

- Troubleshoot issues: If lag is high, I check Logstash logs, then 
  ES bulk queue stats. Common causes are mapping conflicts or GC 
  pressure in ES.

- Topic management: Create topics, set retention, monitor partition 
  distribution.

I haven't built Kafka clusters from scratch, but I understand the 
architecture - brokers, partitions, consumer groups, offsets. At AUTO1's 
scale with billions of logs, Kafka is essential for handling spikes and 
providing replay capability if ingestion fails."
```

### "Why Terraform over other tools?"
```
"Terraform is right for infrastructure provisioning because:

1. Multi-cloud: Works for AWS, GCP, Azure. AUTO1 mentions both AWS and 
   GCP in the job description. Same tool, same language across clouds.

2. State management: Tracks what exists vs what's defined. I know exactly 
   what will change before applying.

3. Plan/Apply workflow: terraform plan shows the diff. Review before 
   making changes. Essential for production safety.

4. Modules: I create reusable modules - VPC, security, etc. Same module 
   used across dev, staging, prod with different variables.

CloudFormation is AWS-only. Ansible is better for configuration management, 
not resource provisioning. Terraform fills the infrastructure provisioning 
gap."
```

### "Why StatefulSet for Elasticsearch on Kubernetes?"
```
"Elasticsearch needs three things that only StatefulSet provides:

1. Stable network identity: ES nodes discover each other by hostname. 
   elasticsearch-1 must stay elasticsearch-1 after restart, not become 
   some random name. StatefulSet guarantees this.

2. Stable storage: Each ES node has its own data on a persistent volume. 
   If the pod restarts, it MUST mount the same volume, not a new empty 
   one. StatefulSet binds each pod to its specific PVC.

3. Ordered operations: When scaling down, StatefulSet removes the newest 
   pod first (elasticsearch-2 before elasticsearch-1). This gives the 
   cluster time to relocate data properly.

A Deployment would create random pod names, might mount wrong volumes, 
and create/delete pods in random order - disaster for a stateful database."
```

---

## Questions YOU Should Ask THEM

### Technical Questions (Shows Depth)
```
1. "What's the current ES cluster scale - node count, daily ingestion 
    volume, query rate?"

2. "I saw Ayd's post about Kibana Alerting migration - how's the GitOps 
    workflow working for alert management?"

3. "What are your typical incidents? What breaks most often?"

4. "How's the on-call rotation structured for the ES team?"

5. "Current ES version and upgrade cadence?"
```

### Team/Culture Questions
```
6. "Mike Rohland has been here 10 years - what keeps the team together?"

7. "What would success look like for this role in the first year?"

8. "How does the ES team collaborate with the 800+ microservice teams?"
```

---

## Closing Statement

When the interview ends:

```
"I'm very interested in this role. Production Elasticsearch at your scale, 
the automation focus, the engineering culture I've seen in your tech blog - 
this is exactly what I'm looking for. 

I'm confident I can contribute from day one on ES operations and grow into 
the areas where I have less experience like ECS. What are the next steps?"
```

---

## Red Flags to Avoid

```
DON'T SAY                              SAY INSTEAD
─────────────────────────────────────────────────────────────────────────
"I'm not an expert in..."              "My experience is with X, and I'm
                                        ready to expand into Y."

"I only have..."                       "I have X years of experience in..."

"I think I can do this..."             "I've done similar work at Deltek."

"I'm not sure, but..."                 "In my experience, the approach is..."

"We don't use Kubernetes"              "At ING Bank I used OpenShift. At 
                                        Deltek we use Docker directly. I 
                                        understand K8s concepts well."

"I need visa sponsorship"              Don't mention unless they ask. 
                                        Focus on what you bring.
```

---

## Final Checklist Before Interview

```
☐ Review TECHNICAL_WALKTHROUGH.md (understand WHY for every component)
☐ Practice the talking points out loud (not just read)
☐ Know your numbers (10+ nodes, 3 clusters, 15 years)
☐ Have 2-3 specific examples ready for each skill
☐ Research Mike Rohland's background (likely interviewer)
☐ Review AUTO1 tech blog posts (shows genuine interest)
☐ Prepare your questions for them
☐ Test your internet/camera/audio for video interview
```
