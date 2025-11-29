# AUTO1 Mock Interview Practice
## Complete HR + Technical Round Simulation

---

## HOW TO USE THIS DOCUMENT

1. **Read each question out loud** (or have someone ask you)
2. **Answer out loud** - not just in your head
3. **Time yourself** - aim for 1-2 minutes per answer
4. **Compare to suggested answer** - adjust your version
5. **Practice until natural** - not memorized, but confident

---

# PART 1: HR ROUND (30-45 minutes)

## Opening Questions

### Q1: "Tell me about yourself"

**Your Answer (1-2 minutes max):**

> "I'm David, a DevOps engineer with 15 years in infrastructure. Currently at Deltek where I specialize in Elasticsearch operations - I manage production clusters with 10+ nodes across 3 environments.
>
> My daily work involves cluster health monitoring through Kibana, managing backup lifecycles with SLM to S3, and doing rolling upgrades with zero data loss. I automate everything with Ansible and Jenkins pipelines.
>
> Before Deltek, I was at ING Bank handling RHEL migrations and Kubernetes operations in a regulated financial environment.
>
> I'm looking for a role where Elasticsearch is central to the business, and AUTO1's vehicle search platform is exactly that. Your scale - billions of logs, 800+ microservices - is the next challenge I want."

**Key points:** Brief history → Current expertise → Why this role

---

### Q2: "Why AUTO1?"

> "Three reasons:
>
> First, search is your product. At Deltek, ES is infrastructure. At AUTO1, vehicle search directly impacts customers. That's more interesting and higher stakes.
>
> Second, your engineering culture. I read your tech blog - the article on migrating from ElastAlert to Kibana Alerting, the KICS integration, the Jenkins optimization. That shows maturity and intentional technical decisions.
>
> Third, the scale. Billions of log lines, 800+ services, multiple countries. That's the level I want to operate at."

---

### Q3: "Why leave your current role?"

> "Deltek has been excellent for building my Elasticsearch expertise. But the ES clusters there are supporting infrastructure - not the core product.
>
> I'm ready for a role where search performance directly impacts business outcomes. AUTO1's vehicle search is customer-facing, high-traffic, and business-critical. That's where I want to apply my skills."

**Never say:** Negative things about current employer, boss, or team.

---

### Q4: "What are your salary expectations?"

> "For a Senior DevOps role in Berlin with Elasticsearch specialization, I'm looking at €75,000 to €90,000 base. But I'm evaluating the total package - relocation support, benefits, growth opportunity. I'm flexible if the overall fit is right."

**Tip:** Research market rates. Don't undersell. They expect negotiation.

---

### Q5: "What's your notice period?"

> "I'd need to check my exact contract terms, but typically [X weeks/months]. I can confirm the exact timeline after we progress."

---

### Q6: "Are you interviewing elsewhere?"

> "I'm selectively exploring opportunities in Germany. AUTO1 is my priority because of the Elasticsearch focus and engineering culture. I'm not in a rush, but I am serious about making a move."

---

### Q7: "Do you have questions for me?"

**Always ask questions. Shows engagement.**

> "Yes, a few:
> - What does the interview process look like from here?
> - How big is the team I'd be joining?
> - What's the relocation support like - timeline, assistance with visa and housing?"

---

## HR Red Flags to Avoid

| ❌ Don't Say | ✅ Say Instead |
|-------------|----------------|
| "My current job is boring" | "I'm looking for more challenge" |
| "My manager is difficult" | "I want a different environment" |
| "I just want to move to Germany" | "This role aligns with my career goals" |
| "I don't know much about AUTO1" | "I researched your tech blog and..." |
| "What's the salary?" (too early) | Wait for them to bring it up |

---

# PART 2: TECHNICAL ROUND (60-90 minutes)

## Elasticsearch Questions

### Q1: "Tell me about your Elasticsearch experience"

> "I manage production ES clusters at Deltek - 10+ nodes across 3 clusters. Daily operations include:
>
> - Monitoring cluster health and performance through Kibana
> - Managing index lifecycles with ILM - hot to warm to delete
> - Automating daily snapshots with SLM to S3
> - Rolling upgrades with zero downtime
> - Troubleshooting issues - slow queries, unassigned shards, heap pressure
>
> I've built Jenkins pipelines that automate our ES operations - health checks, snapshot verification, rolling restarts with proper shard allocation control."

---

### Q2: "How do you do a rolling upgrade?"

> "The process:
>
> 1. **Pre-checks** - Cluster must be green, take snapshot first
>
> 2. **Disable shard allocation**
>    ```
>    PUT _cluster/settings
>    {"persistent": {"cluster.routing.allocation.enable": "primaries"}}
>    ```
>
> 3. **Upgrade nodes one by one** - Master-eligible first, then data nodes
>    - Stop ES
>    - Upgrade package
>    - Start ES
>    - Wait for node to rejoin
>    - Verify with `_cat/nodes`
>
> 4. **Re-enable allocation**
>    ```
>    PUT _cluster/settings
>    {"persistent": {"cluster.routing.allocation.enable": "all"}}
>    ```
>
> 5. **Wait for green**, verify version
>
> At Deltek, this is automated with Ansible playbooks triggered by Jenkins. The pipeline has dry-run mode and requires approval for production."

---

### Q3: "The cluster goes RED. What do you do?"

> "Don't panic - RED means some primary shards are unassigned, not total failure.
>
> **Step 1: Assess scope**
> ```
> GET _cluster/health?level=indices
> GET _cat/indices?v&health=red
> ```
>
> **Step 2: Find unassigned shards**
> ```
> GET _cat/shards?v&h=index,shard,prirep,state,unassigned.reason
> ```
>
> **Step 3: Understand why**
> ```
> GET _cluster/allocation/explain
> ```
>
> **Step 4: Fix based on cause**
> - Disk watermark → Delete old indices or add storage
> - Node down → Check node, wait for recovery
> - Corrupted shard → Restore from snapshot
> - Allocation disabled → Re-enable it
>
> I've handled RED clusters at Deltek. Most recently was a disk watermark issue - we resolved it by deleting old indices and adjusting the ILM policy."

---

### Q4: "How do you troubleshoot slow search queries?"

> "Systematic approach:
>
> **1. Identify the problem scope**
> - Cluster-wide or specific index?
> - Check `_cat/thread_pool` for rejections
> - Check heap usage across nodes
>
> **2. Find slow queries**
> - Enable slow query log
> - Set threshold: `index.search.slowlog.threshold.query.warn: 5s`
>
> **3. Profile specific queries**
> ```
> GET /index/_search
> {
>   "profile": true,
>   "query": { ... }
> }
> ```
>
> **4. Common causes I've seen:**
> - Text search on keyword fields (should use filter)
> - Large result sets without pagination
> - Aggregations on high-cardinality fields
> - Too many shards causing fan-out overhead
>
> **5. Fixes depend on cause:**
> - Add keyword fields for filtering
> - Use filter context instead of query
> - Reduce shard count or consolidate indices
> - Add caching for common queries"

---

### Q5: "Explain ILM and SLM"

> "**ILM (Index Lifecycle Management)**
> Automates index lifecycle through phases:
> - Hot: Active indexing and search (fast storage)
> - Warm: Read-only, less frequent access (cheaper storage)
> - Cold: Rarely accessed, maybe frozen
> - Delete: Remove after retention period
>
> Example policy: Rollover at 50GB or 7 days → Warm after 30 days → Delete after 90 days
>
> **SLM (Snapshot Lifecycle Management)**
> Automates backups:
> - Schedule: When to take snapshots (daily at 2 AM)
> - Repository: Where to store (S3 bucket)
> - Retention: How long to keep (30 snapshots)
>
> At Deltek, we use both. ILM manages log retention. SLM backs up to S3 daily. I've done restore tests - critical to verify backups work."

---

## Jenkins Questions

### Q6: "Tell me about your Jenkins experience"

> "Jenkins is our deployment platform at Deltek. I work with declarative pipelines for:
>
> - **ES operations** - Rolling restarts, snapshot automation, health checks
> - **Infrastructure** - Terraform deployments with plan/approve/apply stages
> - **Ansible orchestration** - Configuration management triggered by Jenkins
>
> Our ES rolling restart pipeline has stages for pre-flight health check, disable allocation, sequential node restarts with validation, re-enable allocation, and final verification. All parameterized with dry-run option.
>
> I've also dealt with Jenkins issues - build queue problems, credential management, slow pipelines."

---

### Q7: "Walk me through a pipeline you've built"

> "Our ES snapshot pipeline:
>
> ```groovy
> pipeline {
>     agent any
>     triggers { cron('0 2 * * *') }  // Daily 2 AM
>     
>     stages {
>         stage('Pre-check') {
>             steps {
>                 script {
>                     // Verify cluster is healthy
>                     def health = sh(script: 'curl -s ES_HOST/_cluster/health | jq -r .status', returnStdout: true).trim()
>                     if (health == 'red') { error('Cluster is RED') }
>                 }
>             }
>         }
>         stage('Create Snapshot') {
>             steps {
>                 sh 'curl -X PUT ES_HOST/_snapshot/repo/snap-${BUILD_NUMBER}'
>             }
>         }
>         stage('Verify') {
>             steps {
>                 sh 'curl -s ES_HOST/_snapshot/repo/snap-${BUILD_NUMBER} | jq .snapshots[0].state'
>             }
>         }
>         stage('Cleanup Old') {
>             steps {
>                 sh './scripts/delete-old-snapshots.sh --keep 30'
>             }
>         }
>     }
>     post {
>         failure { slackSend channel: '#es-alerts', message: 'Snapshot failed!' }
>     }
> }
> ```
>
> Key points: health check before starting, notification on failure, retention management."

---

## Kafka Questions

### Q8: "What's your Kafka experience?"

> "I work with Kafka as part of our log pipeline infrastructure. Logs flow from Filebeat → Kafka → Logstash → Elasticsearch.
>
> My responsibilities:
> - Monitoring consumer lag
> - Troubleshooting message flow issues
> - Verifying integrations when we add new services
>
> I understand the architecture: brokers, topics, partitions, consumer groups, offsets. I haven't built Kafka clusters from scratch, but I can operate and troubleshoot them.
>
> At your scale with billions of logs, Kafka is essential as a buffer - prevents overwhelming ES during traffic spikes and allows replay if ingestion fails."

---

### Q9: "How would you handle high Kafka consumer lag?"

> "First, identify where the lag is:
> ```
> kafka-consumer-groups --describe --group logstash-consumer
> ```
>
> Check which partitions are lagging and by how much.
>
> **Common causes and fixes:**
>
> 1. **Slow consumer processing**
>    - Check Logstash pipeline performance
>    - Maybe ES bulk indexing is slow
>    - Fix: Optimize pipeline, increase workers
>
> 2. **Too few consumers**
>    - Consumer count should match partition count
>    - Fix: Scale consumer group
>
> 3. **Producer spike**
>    - Sudden burst of traffic
>    - Fix: Usually recovers naturally, or scale consumers
>
> 4. **Consumer rebalancing**
>    - Consumers joining/leaving causes pause
>    - Fix: Stabilize consumer group, increase session timeout"

---

## AWS Questions

### Q10: "Tell me about your AWS experience"

> "I've worked primarily with AWS for ES infrastructure:
>
> - **S3** - ES snapshot repository, lifecycle policies for old snapshots
> - **EC2** - ES nodes, Jenkins agents
> - **VPC** - Network design, security groups, private subnets
> - **IAM** - Roles and policies for ES snapshot access, Jenkins permissions
>
> I've built Terraform modules for VPC and disaster recovery infrastructure. At Deltek, I also work with the AWS CLI in automation scripts.
>
> I haven't worked extensively with ECS - my container orchestration is more Kubernetes-based from ING Bank. But the concepts transfer."

---

## Architecture Questions

### Q11: "How would you design a log pipeline at scale?"

> "Based on what I know about AUTO1's scale - billions of logs, 800+ services:
>
> **Collection Layer:**
> - Elastic Agent as DaemonSet on every Kubernetes node
> - Collects container stdout, application logs
> - Lightweight, minimal processing
>
> **Streaming Layer:**
> - Kafka as buffer between collection and processing
> - Decouples producers from consumers
> - Handles traffic spikes
> - Allows replay if processing fails
>
> **Processing Layer:**
> - Logstash or Kafka Connect
> - Parse, enrich, transform
> - Route to different indices based on log type
>
> **Storage Layer:**
> - Elasticsearch cluster with hot/warm architecture
> - ILM for automated lifecycle
> - Coordinating nodes for query load balancing
>
> **Visualization:**
> - Kibana for dashboards and alerting
> - GitOps for alert-as-code
>
> This is what I understand AUTO1 runs based on the job description and your tech blog."

---

## Scenario Questions

### Q12: "Search latency suddenly spikes. How do you investigate?"

> "Systematic approach:
>
> **1. Confirm scope:**
> - All searches or specific index?
> - All users or certain regions?
> - Check Kibana dashboards for pattern
>
> **2. Check cluster health:**
> - `_cluster/health` - Any issues?
> - `_cat/nodes` - All nodes healthy?
> - `_cat/thread_pool` - Search rejections?
>
> **3. Check resources:**
> - Heap pressure on data nodes
> - CPU utilization
> - Disk I/O
>
> **4. Check recent changes:**
> - New deployment?
> - Index mapping change?
> - Traffic spike?
>
> **5. Profile slow queries:**
> - Enable slow query log
> - Use Profile API on sample queries
>
> **6. Common causes:**
> - Large shard size (>50GB)
> - Complex aggregations
> - Missing filter context
> - GC pauses from heap pressure
>
> I'd communicate findings to the team throughout and escalate if needed."

---

### Q13: "You need to add 2 more data nodes. Walk me through it."

> "Assuming we're on AWS with Terraform:
>
> **1. Plan:**
> - Ensure cluster is healthy before changes
> - Announce maintenance window if needed
> - Review node configuration (memory, disk, roles)
>
> **2. Provision:**
> - Add nodes in Terraform
> - Run plan, review, apply
> - Nodes come up and join cluster automatically (discovery)
>
> **3. Verify:**
> ```
> GET _cat/nodes?v
> ```
> - Confirm new nodes joined
> - Check they're accepting shards
>
> **4. Rebalance (if needed):**
> - Cluster should auto-rebalance
> - Monitor shard allocation: `_cat/shards?v`
> - Can force rebalance if needed: `_cluster/reroute`
>
> **5. Update monitoring:**
> - Ensure new nodes in dashboards
> - Alert thresholds may need adjustment
>
> This is a low-risk operation if cluster is healthy. No downtime required."

---

## Culture Fit Questions

### Q14: "Tell me about a time you disagreed with a team decision"

> "At Deltek, the team wanted to upgrade ES directly from 7.10 to 8.x in one jump.
>
> I disagreed - I felt we should go 7.10 → 7.17 first, then 7.17 → 8.x. The documentation recommends upgrading to the last minor version before a major upgrade.
>
> I presented my case with the Elastic upgrade documentation and examples of teams who had issues skipping versions.
>
> The team agreed to the safer path. The upgrade went smoothly with no issues. The extra step added a week but reduced risk significantly."

---

### Q15: "What would you do in your first 90 days?"

> "**First 30 days - Learn:**
> - Understand the ES architecture - cluster topology, indices, data flow
> - Shadow on-call, review runbooks
> - Get familiar with Jenkins pipelines and deployment process
> - Meet the team, understand responsibilities
>
> **Days 30-60 - Contribute:**
> - Handle routine operations independently
> - Take on-call shifts with backup support
> - Start identifying improvement areas
>
> **Days 60-90 - Deliver:**
> - Fully independent on operations
> - Pick one improvement - maybe better alerting, automation gap, documentation
> - Deliver it end-to-end
>
> I'd also be learning the specifics I haven't used before - ECS, Kibana Alerting at scale, your GitOps workflow."

---

## Closing

### Q16: "Do you have questions for us?"

**Always ask. Shows engagement. These are senior-level questions:**

1. "What's your current ES cluster scale - how many indices, daily ingestion volume, query rate?"

2. "I saw Ayd Asraf's post about migrating to Kibana Alerting - how's the GitOps workflow working for alerts?"

3. "What's the typical incident? What breaks most often?"

4. "How's on-call structured?"

5. "Mike Rohland has been here 10 years - what's kept the team together that long?"

6. "What would success look like for this role in the first year?"

---

## End Strong

When they ask if you have anything else:

> "Just that I'm very interested in this role. Production Elasticsearch at your scale, the automation focus, the engineering culture - it's exactly what I'm looking for. I'm confident I can contribute quickly and grow with the team. What are the next steps?"

---

## Summary

| Round | Goal | Time |
|-------|------|------|
| HR | Show motivation, professionalism, no red flags | 30-45 min |
| Technical | Demonstrate you can do the job, specific examples | 60-90 min |
| Closing | Express clear interest, ask for next steps | 5 min |

**You're not hoping to get hired. You're showing them why they need you.**

Good luck! 🚀
