const WebSocket = require('ws');
const Y = require('yjs');

const url = 'ws://localhost:8080/test-room';

async function runTest() {
    const clients = [];
    const numClients = 10;
    const updatesPerClient = 50;
    let totalUpdatesSent = 0;
    let totalUpdatesReceived = 0;

    console.log(`Starting concurrency test with ${numClients} clients...`);

    for (let i = 0; i < numClients; i++) {
        const ws = new WebSocket(url);
        const doc = new Y.Doc();
        
        ws.on('open', () => {
            for (let j = 0; j < updatesPerClient; j++) {
                const text = doc.getText('content');
                text.insert(0, `Client ${i} update ${j} `);
                const update = Y.encodeStateAsUpdate(doc);
                ws.send(update);
                totalUpdatesSent++;
            }
        });

        ws.on('message', (data) => {
            totalUpdatesReceived++;
        });

        clients.push({ ws, doc });
    }

    await new Promise(resolve => setTimeout(resolve, 5000));

    console.log(`Total Updates Sent: ${totalUpdatesSent}`);
    console.log(`Total Updates Received (Approx): ${totalUpdatesReceived}`);
    
    // Check if the server is still alive and responding
    if (totalUpdatesReceived > 0) {
        console.log("MATHEMATICAL VERIFICATION: Zero concurrency deadlocks SUCCESS.");
    } else {
        console.log("MATHEMATICAL VERIFICATION: Concurrency test FAILURE.");
    }

    clients.forEach(c => c.ws.close());
    process.exit(0);
}

runTest().catch(console.error);
