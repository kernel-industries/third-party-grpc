#include "hello.grpc.pb.h"
#include "hello.pb.h"

#include <grpcpp/grpcpp.h>

#include <iostream>
#include <string>

int main()
{
    smoke::HelloRequest req;
    req.set_name("unreal");
    req.mutable_sent_at()->set_seconds(1700000000);

    std::string wire;
    if (!req.SerializeToString(&wire))
    {
        std::cerr << "SerializeToString failed\n";
        return 1;
    }

    smoke::HelloRequest decoded;
    if (!decoded.ParseFromString(wire) || decoded.name() != "unreal" || decoded.sent_at().seconds() != 1700000000)
    {
        std::cerr << "ParseFromString mismatch\n";
        return 1;
    }

    auto ssl_creds = grpc::SslCredentials(grpc::SslCredentialsOptions{});
    auto channel = grpc::CreateChannel("127.0.0.1:50051", ssl_creds);
    auto stub = smoke::Greeter::NewStub(channel);
    grpc::ServerBuilder builder;
    (void)stub;
    (void)builder;

    std::cout << "gRPC smoke test passed (gRPC " << grpc::Version() << ")\n";
    return 0;
}
